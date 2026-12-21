const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {onDocumentWritten} = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

function requireAuth(request) {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "You must be signed in.");
  }
  if (request.auth.token.disabled === true) {
    throw new HttpsError("permission-denied", "This account is disabled.");
  }
  return request.auth;
}

function requireAdmin(request) {
  const auth = requireAuth(request);
  if (auth.token.admin !== true) {
    throw new HttpsError("permission-denied", "Admin access required.");
  }
  return auth;
}

function asNumber(v, field) {
  const n = Number(v);
  if (!Number.isFinite(n)) throw new HttpsError("invalid-argument", `Invalid ${field}.`);
  return n;
}

exports.placeOrder = onCall(async (request) => {
  const auth = requireAuth(request);
  const uid = auth.uid;
  const data = request.data || {};
  const address = data.address;
  const paymentMethod = String(data.paymentMethod || "").trim();
  const clientOrderId = String(data.clientOrderId || "").trim();
  const requestedItems = Array.isArray(data.items) ? data.items : [];
  const allowedPaymentMethods = new Set(["Cash on Delivery", "Dummy Card"]);

  if (!clientOrderId || clientOrderId.length < 8 || clientOrderId.length > 120) {
    throw new HttpsError("invalid-argument", "Invalid order request id.");
  }
  if (!address || typeof address !== "object") {
    throw new HttpsError("invalid-argument", "Delivery address is required.");
  }
  const requiredAddr = ["label", "line1", "city", "state", "postalCode", "phone"];
  for (const k of requiredAddr) {
    const val = String(address[k] || "").trim();
    if (!val) {
      throw new HttpsError("invalid-argument", "Delivery address is incomplete.");
    }
    if (val.length > 120) {
      throw new HttpsError("invalid-argument", "Delivery address field is too long.");
    }
  }
  if (String(address.line2 || "").length > 120) {
    throw new HttpsError("invalid-argument", "Delivery address field is too long.");
  }
  if (!paymentMethod) {
    throw new HttpsError("invalid-argument", "Payment method is required.");
  }
  const paymentMethodOk = allowedPaymentMethods.has(paymentMethod) || /^Dummy Card \(.{1,80}\)$/.test(paymentMethod);
  if (!paymentMethodOk) {
    throw new HttpsError("invalid-argument", "Invalid payment method.");
  }
  if (requestedItems.length === 0) {
    throw new HttpsError("invalid-argument", "Cart is empty.");
  }
  if (requestedItems.length > 50) {
    throw new HttpsError("invalid-argument", "Too many items in cart.");
  }

  // Normalize and validate requested items (client quantities only; price/stock validated from DB)
  const items = requestedItems.map((it) => {
    const productId = String((it || {}).productId || "").trim();
    const quantity = Math.floor(asNumber((it || {}).quantity, "quantity"));
    if (!productId) throw new HttpsError("invalid-argument", "Invalid product in cart.");
    if (quantity < 1 || quantity > 99) {
      throw new HttpsError("invalid-argument", "Invalid quantity.");
    }
    return {productId, quantity};
  });

  const orderRef = db.collection("orders").doc(clientOrderId);
  const userRef = db.collection("users").doc(uid);

  const result = await db.runTransaction(async (tx) => {
    const existingOrder = await tx.get(orderRef);
    if (existingOrder.exists) {
      const existing = existingOrder.data() || {};
      if (existing.userId !== uid) {
        throw new HttpsError("already-exists", "Order request id conflict.");
      }
      // Idempotent: return existing order (prevents duplicate creation)
      return {orderId: orderRef.id, total: Number(existing.total || 0), alreadyExists: true};
    }

    const userSnap = await tx.get(userRef);
    const userData = userSnap.exists ? (userSnap.data() || {}) : {};
    const userName = String(userData.name || request.auth.token.name || "Customer");
    const userEmail = String(userData.email || request.auth.token.email || "");

    // Read all products first (all reads before writes in transaction)
    const productRefs = items.map((i) => db.collection("products").doc(i.productId));
    const productSnaps = await tx.getAll(...productRefs);

    let subtotal = 0;
    const orderItems = [];
    for (let i = 0; i < items.length; i++) {
      const item = items[i];
      const snap = productSnaps[i];
      if (!snap.exists) {
        throw new HttpsError("failed-precondition", "A product in your cart is no longer available.");
      }
      const p = snap.data() || {};
      const stock = Math.floor(Number(p.stock || 0));
      const price = Number(p.price);
      const name = String(p.name || "Product");
      const imageUrl = String(p.imageUrl || "");
      if (!Number.isFinite(price) || price < 0) {
        throw new HttpsError("failed-precondition", `Invalid price for ${name}.`);
      }
      if (!Number.isFinite(stock) || stock < 0) {
        throw new HttpsError("failed-precondition", `Invalid stock for ${name}.`);
      }
      if (item.quantity > stock) {
        throw new HttpsError("failed-precondition", `Insufficient stock for ${name}. Only ${stock} left.`);
      }
      subtotal += price * item.quantity;
      orderItems.push({
        productId: item.productId,
        name,
        imageUrl,
        price,
        quantity: item.quantity,
      });
    }

    const total = Number(subtotal.toFixed(2));
    subtotal = Number(subtotal.toFixed(2));

    // Writes: decrement stock, create order, clear cart
    for (let i = 0; i < items.length; i++) {
      const snap = productSnaps[i];
      const p = snap.data() || {};
      const stock = Math.floor(Number(p.stock || 0));
      const newStock = stock - items[i].quantity;
      if (newStock < 0) {
        throw new HttpsError("failed-precondition", `Insufficient stock for ${String(p.name || "product")}.`);
      }
      tx.update(snap.ref, {
        stock: newStock,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }

    tx.set(orderRef, {
      userId: uid,
      userName,
      userEmail,
      items: orderItems,
      subtotal,
      total,
      status: "Pending",
      paymentStatus: "Paid (Dummy)",
      deliveryAddress: {
        label: String(address.label || ""),
        line1: String(address.line1 || ""),
        line2: String(address.line2 || ""),
        city: String(address.city || ""),
        state: String(address.state || ""),
        postalCode: String(address.postalCode || ""),
        phone: String(address.phone || ""),
      },
      paymentMethod: paymentMethod,
      clientOrderId,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    for (const item of items) {
      tx.delete(userRef.collection("cartItems").doc(item.productId));
    }

    return {orderId: orderRef.id, total, alreadyExists: false};
  });

  return result;
});

exports.setUserDisabled = onCall(async (request) => {
  const adminAuth = requireAdmin(request);
  const targetUid = String((request.data || {}).uid || "").trim();
  const disabled = Boolean((request.data || {}).disabled);
  if (!targetUid) throw new HttpsError("invalid-argument", "User id is required.");
  if (targetUid === adminAuth.uid && disabled) {
    throw new HttpsError("failed-precondition", "You cannot disable your own account.");
  }

  await admin.auth().updateUser(targetUid, {disabled});
  // Set custom claim marker so rules can block disabled users
  const userRecord = await admin.auth().getUser(targetUid);
  const existingClaims = userRecord.customClaims || {};
  await admin.auth().setCustomUserClaims(targetUid, {...existingClaims, disabled});

  await db.collection("users").doc(targetUid).set({
    disabled,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, {merge: true});

  return {ok: true, uid: targetUid, disabled};
});

exports.setUserAdminRole = onCall(async (request) => {
  const adminAuth = requireAdmin(request);
  const targetUid = String((request.data || {}).uid || "").trim();
  const makeAdmin = Boolean((request.data || {}).admin);
  if (!targetUid) throw new HttpsError("invalid-argument", "User id is required.");
  if (targetUid === adminAuth.uid && !makeAdmin) {
    throw new HttpsError("failed-precondition", "You cannot remove your own admin role.");
  }

  const userRecord = await admin.auth().getUser(targetUid);
  const existingClaims = userRecord.customClaims || {};
  await admin.auth().setCustomUserClaims(targetUid, {...existingClaims, admin: makeAdmin});
  await db.collection("users").doc(targetUid).set({
    role: makeAdmin ? "admin" : "user",
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, {merge: true});

  return {ok: true, uid: targetUid, admin: makeAdmin};
});

async function recomputeProductRating(productId) {
  const reviewsSnap = await db.collection("products").doc(productId).collection("reviews").get();
  let sum = 0;
  let count = 0;
  reviewsSnap.forEach((doc) => {
    const r = Number((doc.data() || {}).rating || 0);
    if (r >= 1 && r <= 5) {
      sum += r;
      count += 1;
    }
  });
  const avg = count === 0 ? 0 : Number((sum / count).toFixed(2));
  await db.collection("products").doc(productId).set({
    averageRating: avg,
    reviewCount: count,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, {merge: true});
}

async function recomputeSellerRating(sellerId) {
  const snap = await db.collection("sellers").doc(sellerId).collection("ratings").get();
  let sum = 0;
  let count = 0;
  snap.forEach((doc) => {
    const r = Number((doc.data() || {}).rating || 0);
    if (r >= 1 && r <= 5) {
      sum += r;
      count += 1;
    }
  });
  const avg = count === 0 ? 0 : Number((sum / count).toFixed(2));
  await db.collection("sellers").doc(sellerId).set({
    averageRating: avg,
    ratingCount: count,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, {merge: true});
}

exports.onProductReviewWritten = onDocumentWritten("products/{productId}/reviews/{userId}", async (event) => {
  const productId = event.params.productId;
  await recomputeProductRating(productId);
});

exports.onSellerRatingWritten = onDocumentWritten("sellers/{sellerId}/ratings/{userId}", async (event) => {
  const sellerId = event.params.sellerId;
  await recomputeSellerRating(sellerId);
});


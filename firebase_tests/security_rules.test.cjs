const { readFileSync } = require("node:fs");
const { before, after, beforeEach, describe, it } = require("node:test");
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require("@firebase/rules-unit-testing");
const { doc, getDoc, setDoc, updateDoc, serverTimestamp } = require("firebase/firestore");
const { ref, uploadBytes } = require("firebase/storage");

let testEnv;

async function seed() {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, "users/user1"), { name: "User One", email: "u1@test.com", role: "user", disabled: false });
    await setDoc(doc(db, "users/admin1"), { name: "Admin", email: "admin@test.com", role: "admin", disabled: false });
    await setDoc(doc(db, "products/p1"), {
      name: "Baby Toy", brand: "Brand", description: "Desc", category: "Toys", imageUrl: "",
      price: 10, stock: 5, averageRating: 0, reviewCount: 0, sellerId: "s1", sellerName: "Seller",
      featured: false, isPopular: false
    });
    await setDoc(doc(db, "sellers/s1"), { name: "Seller", averageRating: 0, ratingCount: 0 });
    await setDoc(doc(db, "orders/o1"), { userId: "user1", status: "Pending", total: 10, items: [] });
    await setDoc(doc(db, "users/user1/cartItems/p1"), { productId: "p1", name: "Baby Toy", quantity: 1, price: 10, stock: 5 });
    await setDoc(doc(db, "support_requests/r1"), { userId: "user1", subject: "Help", message: "Hi", status: "Open" });
  });
}

describe("BabyShopHub security rules", () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId: "babyshophub-test",
      firestore: { rules: readFileSync("../firestore.rules", "utf8") },
      storage: { rules: readFileSync("../storage.rules", "utf8") },
    });
  });

  beforeEach(async () => {
    await testEnv.clearFirestore();
    await testEnv.clearStorage();
    await seed();
  });

  after(async () => {
    await testEnv.cleanup();
  });

  it("allows public product read but denies non-admin product write", async () => {
    const anonDb = testEnv.unauthenticatedContext().firestore();
    const userDb = testEnv.authenticatedContext("user1", { disabled: false, admin: false }).firestore();
    await assertSucceeds(getDoc(doc(anonDb, "products/p1")));
    await assertFails(setDoc(doc(userDb, "products/p2"), { name: "X" }));
  });

  it("allows admin product write", async () => {
    const adminDb = testEnv.authenticatedContext("admin1", { disabled: false, admin: true }).firestore();
    await assertSucceeds(setDoc(doc(adminDb, "products/p2"), {
      name: "New", brand: "B", description: "D", category: "Toys", imageUrl: "", price: 1, stock: 1,
      averageRating: 0, reviewCount: 0, sellerId: "s1", sellerName: "Seller", featured: false, isPopular: false
    }));
  });

  it("blocks user from reading another user's cart and allows own cart", async () => {
    const userDb = testEnv.authenticatedContext("user1", { disabled: false, admin: false }).firestore();
    const otherDb = testEnv.authenticatedContext("user2", { disabled: false, admin: false }).firestore();
    await assertSucceeds(getDoc(doc(userDb, "users/user1/cartItems/p1")));
    await assertFails(getDoc(doc(otherDb, "users/user1/cartItems/p1")));
  });

  it("prevents user from self-elevating role", async () => {
    const userDb = testEnv.authenticatedContext("user1", { disabled: false, admin: false }).firestore();
    await assertFails(updateDoc(doc(userDb, "users/user1"), { role: "admin" }));
    await assertFails(setDoc(doc(userDb, "users/user1"), { name: "User One", email: "u1@test.com", role: "admin", disabled: false }));
  });

  it("denies client order creation and allows owner read", async () => {
    const userDb = testEnv.authenticatedContext("user1", { disabled: false, admin: false }).firestore();
    const otherDb = testEnv.authenticatedContext("user2", { disabled: false, admin: false }).firestore();
    await assertFails(setDoc(doc(userDb, "orders/o2"), { userId: "user1", status: "Pending", total: 1, items: [] }));
    await assertSucceeds(getDoc(doc(userDb, "orders/o1")));
    await assertFails(getDoc(doc(otherDb, "orders/o1")));
  });

  it("allows admin constrained order status update only", async () => {
    const adminDb = testEnv.authenticatedContext("admin1", { disabled: false, admin: true }).firestore();
    await assertSucceeds(updateDoc(doc(adminDb, "orders/o1"), { status: "Shipped", updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(doc(adminDb, "orders/o1"), { status: "Shipped", total: 999 }));
  });

  it("allows owner review create and denies mismatched user", async () => {
    const userDb = testEnv.authenticatedContext("user1", { disabled: false, admin: false }).firestore();
    await assertSucceeds(setDoc(doc(userDb, "products/p1/reviews/user1"), {
      productId: "p1", userId: "user1", userName: "User One", rating: 5, comment: "Great product", createdAt: serverTimestamp()
    }));
    await assertFails(setDoc(doc(userDb, "products/p1/reviews/user2"), {
      productId: "p1", userId: "user2", userName: "User One", rating: 5, comment: "Bad", createdAt: serverTimestamp()
    }));
  });

  it("enforces storage image rules for admin-only writes and image validation", async () => {
    const adminStorage = testEnv.authenticatedContext("admin1", { disabled: false, admin: true }).storage();
    const userStorage = testEnv.authenticatedContext("user1", { disabled: false, admin: false }).storage();
    const bytes = new Uint8Array([137, 80, 78, 71]); // png header bytes (enough for rule checks)
    const adminRef = ref(adminStorage, "product_images/p1.png");
    await assertSucceeds(uploadBytes(adminRef, bytes, { contentType: "image/png" }));

    const userRef = ref(userStorage, "product_images/p2.png");
    await assertFails(uploadBytes(userRef, bytes, { contentType: "image/png" }));

    const badTypeRef = ref(adminStorage, "product_images/p3.txt");
    await assertFails(uploadBytes(badTypeRef, new Uint8Array([1, 2, 3]), { contentType: "text/plain" }));
  });
});

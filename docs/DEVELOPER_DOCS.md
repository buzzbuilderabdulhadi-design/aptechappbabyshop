# BabyShopHub Developer Documentation

## Architecture
Simple layered structure:
- `lib/core/` - theme, constants, utilities
- `lib/models/` - Firestore serialization models
- `lib/services/` - Firebase/Auth/Firestore/Storage/Functions-facing logic
- `lib/widgets/` - reusable UI components
- `lib/screens/` - feature screens by domain

State uses Flutter built-ins (`StreamBuilder`, `FutureBuilder`, `setState`). Firestore streams provide real-time UI updates.

## Firebase / Backend Configuration
- `lib/firebase_options.dart` contains **placeholders** until `flutterfire configure` is run.
- `firebase.json` configures Firestore/Storage rules, Functions source, and emulator ports.
- Deploy rules/functions with Firebase CLI (see README).

## Security & Trust Boundaries

### Firestore rules (`firestore.rules`)
- Auth required for protected data; disabled-token users denied (`request.auth.token.disabled != true`).
- `users/{uid}`: owner/admin read; owner create limited to role `user`; owner cannot change `role/disabled/email/createdAt`; admin can manage.
- `users/{uid}/cartItems|addresses|paymentMethods`: owner/admin only with field validation; payment methods reject `cardNumber`/`cvv`.
- `products/{id}` and `categories/{id}`: public read, admin-only write.
- `products/{id}/reviews/{uid}` and `sellers/{id}/ratings/{uid}`: public read; signed-in owner create/update only for own uid; rating/comment validation; admin delete allowed.
- `orders/{id}`: **client create disabled**; owner/admin read; admin-only status update with constrained status values.
- `support_requests/{id}`: owner create/read with validation; admin-only response/status updates.

### Storage rules (`storage.rules`)
- `product_images/{imageId}`: signed-in read; admin-only write/delete.
- Upload validation: image content type only (`jpeg/png/webp`) and `< 5MB`.
- All other paths denied.

### Cloud Functions (`functions/index.js`)
- `placeOrder` (callable): validates auth/disabled, address/payment/items, validates stock/prices against Firestore in a transaction, decrements stock atomically, creates order, clears cart. Uses `clientOrderId` as order doc id for idempotency/duplicate prevention.
- `setUserDisabled` (admin-only): updates Firebase Auth disabled flag, sets `disabled` custom claim, mirrors Firestore.
- `setUserAdminRole` (admin-only): sets admin custom claim and mirrors Firestore role.
- `onProductReviewWritten` / `onSellerRatingWritten`: recompute aggregates from source review docs (trusted aggregation).

## Data Model (actual)

### `users/{uid}`
`name, email, role(user|admin), phone?, disabled?, createdAt, updatedAt`
Subcollections:
- `cartItems/{productId}`: `productId,name,brand,imageUrl,price,quantity,stock,updatedAt`
- `addresses/{addressId}`: `label,line1,line2,city,state,postalCode,phone,isDefault`
- `paymentMethods/{methodId}`: `type,label,last4,isDefault` (no real card data)

### `products/{productId}`
`name,brand,description,category,imageUrl,price,stock,averageRating,reviewCount,sellerId,sellerName,featured,isPopular,createdAt,updatedAt`
- `reviews/{uid}`: `productId,userId,userName,rating,comment,createdAt,updatedAt`

### `sellers/{sellerId}`
`name,averageRating,ratingCount,createdAt,updatedAt`
- `ratings/{uid}`: `sellerId,userId,userName,rating,comment,createdAt,updatedAt`

### `orders/{orderId}` (created by Cloud Function; doc id = clientOrderId)
`userId,userName,userEmail,items[{productId,name,imageUrl,price,quantity}],subtotal,total,status,paymentStatus,deliveryAddress{...},paymentMethod,clientOrderId,createdAt,updatedAt`

### `support_requests/{requestId}`
`userId,userName,email,subject,message,status,adminResponse,createdAt,updatedAt`

## Admin Setup
- Register user normally.
- Use `scripts/set_admin_claim.js` with a Firebase Admin service-account key (local only, never committed).
- User must sign out/in to refresh claims.

## Android/Firebase Config Notes
- Android package/id: `com.babyshophub.babyshophub` (`android/app/build.gradle.kts` and `MainActivity.kt`).
- `android/app/google-services.json` is **not present** in repo and must be generated/downloaded via FlutterFire/Firebase Console.
- `firebase.json` currently contains placeholder IDs; `flutterfire configure` should replace with real project values.

## Tests
- Flutter tests (`test/`): unit/model/service/widget/integration-style app flow tests using fakes.
- Firebase Emulator rules tests (`firebase_tests/security_rules.test.js`): validates Firestore/Storage rule enforcement for key allow/deny cases.

## Known Limits
- Payment is simulated only.
- Emulator rules tests and live Firebase behavior require local Firebase CLI/Java/emulator runtime and real Firebase project config.

# BabyShopHub

BabyShopHub is a Flutter + Firebase mobile shopping application for baby products. It includes customer shopping flows and a built-in admin panel. Privileged operations are enforced server-side (Firestore/Storage rules + Cloud Functions + Auth custom claims).

## Tech Stack
- **Frontend:** Flutter (Material 3), Dart
- **Backend:** Firebase Auth, Cloud Firestore, Firebase Storage, Cloud Functions (Node.js)
- **Platform targets:** Android (primary), iOS/Web (Flutter-supported; Firebase config required per platform)

## Implemented Features

### Customer
- Register, login, logout, forgot-password email reset
- Home/catalog browsing, category filter, search (name/brand/category)
- Product details (image, brand, description, price, stock, reviews, average rating, seller info)
- Cart (add/update/remove, stock validation, persisted per user in Firestore)
- Checkout with saved address selection and dummy payment method selection
- Order placement via Cloud Function (server-side price/stock validation, atomic stock decrement, cart clear, duplicate-order prevention)
- Order history and real-time order status tracking
- Product reviews (one per user per product, editable) and seller ratings
- Profile edit, address book, dummy payment preferences (label/last4 only)
- Customer support request submission and status/response tracking

### Admin (secured)
- Admin dashboard (Products / Orders / Users / Support)
- Product CRUD + image upload to Firebase Storage
- Order status management
- User role admin toggle and disable/enable (via Cloud Functions; Auth disabled + custom claim + Firestore mirror)
- Support request response/status updates

## Security Model (actual)
- **Firestore rules (`firestore.rules`)**: owner-only access for user profile/cart/addresses/payment methods; users cannot self-elevate `role`/`disabled`; products/categories/sellers public read, admin-only write; reviews/seller ratings owner-create/update with validation (one doc per user); orders are **not client-creatable** (`allow create: if false`) and admin-only status updates; support requests validated on create.
- **Storage rules (`storage.rules`)**: signed-in read for product images; admin-only create/update/delete; image content-type allowlist (jpeg/png/webp) and 5MB max size; all other paths denied.
- **Cloud Functions (`functions/index.js`)**:
  - `placeOrder` (callable): auth + disabled check, server-side validation, transaction verifies stock/prices from Firestore, decrements inventory atomically, creates order, clears cart; idempotent by `clientOrderId` (prevents duplicates).
  - `setUserDisabled` (admin-only callable): disables Firebase Auth user, sets `disabled` custom claim, mirrors in Firestore.
  - `setUserAdminRole` (admin-only callable): sets/removes `admin` custom claim, mirrors role in Firestore.
  - `onProductReviewWritten` / `onSellerRatingWritten` (triggers): recompute trusted aggregate rating/count from actual review docs.
- **Client safeguards**: disabled-account sign-out check on login; admin UI gated by claims/role for convenience only (rules/functions are authoritative).

## Project Structure
```
lib/
  core/ models/ services/ widgets/
  screens/ (auth, home, products, cart, checkout, orders, profile, support, admin)
  firebase_options.dart        # placeholder; regenerate with FlutterFire
functions/
  index.js                     # Cloud Functions (trusted backend)
  package.json
scripts/
  set_admin_claim.js           # bootstrap first admin (Admin SDK)
firebase_tests/                # Firestore/Storage rules tests (Firebase Emulator)
test/                          # Flutter unit/widget/integration-style tests
firestore.rules
storage.rules
firebase.json
```

## Prerequisites (Windows)
- Flutter SDK (stable) on PATH (or use local SDK: `C:\Users\buzzb\Desktop\flutter\bin\flutter.bat`)
- Node.js 20+ and npm
- Firebase CLI: `npm install -g firebase-tools`
- A Firebase project (Firebase Console)
- Android Studio + Android SDK / emulator (for Android run)

## Firebase Setup (exact Windows commands)

1. **Sign in and select project**
   ```powershell
   npm install -g firebase-tools
   firebase login
   firebase use --add
   ```
   Select your Firebase project and give it an alias (for example `default`).

2. **Enable Firebase products in Console**
   - Authentication > Sign-in method > enable **Email/Password**
   - Firestore Database > Create database
   - Storage > Get started
   - (Functions requires Blaze plan for deployment; emulator works without Blaze)

3. **Configure FlutterFire (generates real `lib/firebase_options.dart`)**
   ```powershell
   dart pub global activate flutterfire_cli
   flutterfire configure --project=<YOUR_FIREBASE_PROJECT_ID>
   ```
   This updates `lib/firebase_options.dart` and can add platform app config. For Android, ensure `android/app/google-services.json` is downloaded/placed by FlutterFire.

4. **Install Cloud Functions dependencies**
   ```powershell
   cd functions
   npm install
   cd ..
   ```

5. **Deploy rules and functions**
   ```powershell
   firebase deploy --only firestore:rules,storage:rules,functions
   ```
   Or deploy individually:
   ```powershell
   firebase deploy --only firestore:rules
   firebase deploy --only storage:rules
   firebase deploy --only functions
   ```

6. **Create/bootstrap an admin account (secure)**
   - Register a normal user in the app (or create in Firebase Auth Console).
   - Copy the user's UID.
   - Download a service-account key JSON from Firebase Console > Project settings > Service accounts > Generate new private key. **Do not commit it.**
   ```powershell
   cd scripts
   npm install firebase-admin
   node set_admin_claim.js C:\secure\path\serviceAccountKey.json <USER_UID>
   cd ..
   ```
   The admin user must sign out and sign back in to refresh token claims.

## Run the Android App (Windows)
```powershell
cd C:\Users\buzzb\Desktop\appbabyshophub
C:\Users\buzzb\Desktop\flutter\bin\flutter.bat pub get
C:\Users\buzzb\Desktop\flutter\bin\flutter.bat devices
C:\Users\buzzb\Desktop\flutter\bin\flutter.bat run -d android
```
If `flutter` is on PATH, use `flutter` instead of the full path.

## Local Verification Commands (Windows)
```powershell
cd C:\Users\buzzb\Desktop\appbabyshophub
C:\Users\buzzb\Desktop\flutter\bin\flutter.bat pub get
C:\Users\buzzb\Desktop\flutter\bin\flutter.bat analyze
C:\Users\buzzb\Desktop\flutter\bin\flutter.bat test
```

Cloud Functions syntax check (no Firebase credentials required):
```powershell
cd C:\Users\buzzb\Desktop\appbabyshophub\functions
node --check index.js
```

## Firebase Emulator Tests (requires Firebase CLI + Java 25+)
```powershell
$env:JAVA_HOME='C:\path\to\jdk-25'
$env:Path="$env:JAVA_HOME\bin;$env:Path"

cd C:\Users\buzzb\Desktop\appbabyshophub\firebase_tests
npm install
cd ..
firebase emulators:exec --only firestore,storage,auth --project babyshophub-test "cd firebase_tests && npm test"
```
> These tests run locally against the Firebase Emulator (no real Firebase project needed).

## Important Notes
- No real payment processing. Checkout is dummy/simulated only.
- No real card numbers/CVV are stored (only label/type/last4).
- Do not commit service-account keys, `google-services.json` with real project secrets you wish to keep private, or other credentials.
- `firebase_options.dart` currently contains placeholders until you run `flutterfire configure`.
- Admin access requires custom claims; UI checks are not security.

# BabyShopHub Demo Video Script / Checklist

Use this checklist to record a short demo (3–6 minutes) showing the complete working app.
**Do not claim a video was recorded unless an actual video file exists.**

## Setup before recording
- [ ] Firebase project configured and `flutterfire configure` completed
- [ ] Auth (Email/Password), Firestore, and Storage enabled
- [ ] Rules deployed
- [ ] At least 1 admin user configured (custom claim) and 1 normal user
- [ ] A few products added (with images) across categories

## Recording checklist

### 1. Intro (10s)
- [ ] Show app launch and login screen with BabyShopHub branding

### 2. Registration & Auth (30s)
- [ ] Register a new user (show validation briefly)
- [ ] Log in
- [ ] Show password reset option (trigger email)

### 3. Home & Browsing (40s)
- [ ] Show home screen: categories, featured, new arrivals, popular
- [ ] Tap a category and show filtered products
- [ ] Use search (name/brand/category) and show a result
- [ ] Show empty search state (quick)

### 4. Product details & reviews (40s)
- [ ] Open a product detail (image, price, stock, seller, rating)
- [ ] Add a product review/rating
- [ ] Show average rating update
- [ ] Submit a seller rating

### 5. Cart (30s)
- [ ] Add product to cart
- [ ] Open cart, increase/decrease quantity, remove an item
- [ ] Show subtotal/total

### 6. Checkout & order (40s)
- [ ] Proceed to checkout
- [ ] Add/select delivery address
- [ ] Select dummy payment method (mention simulated)
- [ ] Place order and show order confirmation screen

### 7. Orders & real-time tracking (30s)
- [ ] Open Orders list and order details
- [ ] Show status timeline

### 8. Profile & support (30s)
- [ ] Edit profile
- [ ] Show address management and payment preferences
- [ ] Submit a support/feedback message

### 9. Admin panel (60s)
- [ ] Log in as admin
- [ ] Show admin dashboard
- [ ] Add/edit a product (including image upload) and show it on home
- [ ] View users list / role flag
- [ ] Update an order status
- [ ] Open support inquiry and respond
- [ ] Show the user order screen updating in real time after status change

### 10. Outro (10s)
- [ ] Log out

## Recording notes
- Capture both mobile UI and (optionally) Firebase console for real-time updates.
- Keep audio brief and clear; highlight security (rules/custom claims) and dummy payments.

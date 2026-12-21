import "package:flutter/material.dart";
import "../../core/constants.dart";
import "../../core/utils.dart";
import "../../models/app_user.dart";
import "../../models/product.dart";
import "../../models/review.dart";
import "../../services/auth_service.dart";
import "../../services/cart_service.dart";
import "../../services/product_service.dart";
import "../../widgets/common_widgets.dart";

class ProductDetailScreen extends StatefulWidget {
  final String productId;
  final ProductService? productService;
  final CartService? cartService;
  final AuthService? authService;
  const ProductDetailScreen({super.key, required this.productId, this.productService, this.cartService, this.authService});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late ProductService _productService;
  late CartService _cartService;
  late AuthService _auth;
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    _productService = widget.productService ?? ProductService();
    _cartService = widget.cartService ?? CartService();
    _auth = widget.authService ?? AuthService();
  }

  @override
  void didUpdateWidget(covariant ProductDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productService != widget.productService && widget.productService != null) {
      _productService = widget.productService!;
    }
    if (oldWidget.cartService != widget.cartService && widget.cartService != null) {
      _cartService = widget.cartService!;
    }
    if (oldWidget.authService != widget.authService && widget.authService != null) {
      _auth = widget.authService!;
    }
  }

  Future<void> _addToCart(Product product) async {
    final uid = _auth.auth.currentUser?.uid;
    if (uid == null) return;
    setState(() => _adding = true);
    try {
      await _cartService.addToCart(uid: uid, product: product);
      if (mounted) showAppSnackBar(context, "${product.name} added to cart.");
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString().replaceFirst("Exception: ", ""), error: true);
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _showReviewDialog(Product product, AppUser? user, ProductReview? existing) async {
    if (user == null) return;
    final rating = ValueNotifier<double>(existing?.rating ?? 5);
    final controller = TextEditingController(text: existing?.comment ?? '');
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(existing == null ? "Write a review" : "Edit your review"),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Align(alignment: Alignment.centerLeft, child: Text("Rating")),
              ValueListenableBuilder<double>(
                valueListenable: rating,
                builder: (context, value, _) => Row(
                  children: List.generate(5, (i) {
                    final star = i + 1;
                    return IconButton(
                      onPressed: () => rating.value = star.toDouble(),
                      icon: Icon(star <= value ? Icons.star_rounded : Icons.star_outline_rounded, color: const Color(0xFFF2B66D)),
                    );
                  }),
                ),
              ),
              TextFormField(
                controller: controller,
                maxLines: 4,
                decoration: const InputDecoration(labelText: "Your review", alignLabelWithHint: true),
                validator: (v) => (v == null || v.trim().length < 5) ? "Please write a short review." : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                await _productService.submitReview(
                  productId: product.id,
                  userId: user.id,
                  userName: user.name,
                  rating: rating.value,
                  comment: controller.text,
                );
                if (context.mounted) Navigator.pop(context, true);
              } catch (e) {
                if (context.mounted) showAppSnackBar(context, e.toString().replaceFirst("Exception: ", ""), error: true);
              }
            },
            child: const Text("Submit"),
          ),
        ],
      ),
    );
    if (saved == true && mounted) showAppSnackBar(context, "Review saved.");
  }

  Future<void> _showSellerRatingDialog(Product product, AppUser? user) async {
    if (user == null) return;
    if (product.sellerId.isEmpty) {
      showAppSnackBar(context, "Seller information is not available for this product.", error: true);
      return;
    }
    final rating = ValueNotifier<double>(5);
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Rate seller"),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(alignment: Alignment.centerLeft, child: Text("How was ${product.sellerName}?")),
              ValueListenableBuilder<double>(
                valueListenable: rating,
                builder: (context, value, _) => Row(
                  children: List.generate(5, (i) {
                    final star = i + 1;
                    return IconButton(
                      onPressed: () => rating.value = star.toDouble(),
                      icon: Icon(star <= value ? Icons.star_rounded : Icons.star_outline_rounded, color: const Color(0xFFF2B66D)),
                    );
                  }),
                ),
              ),
              TextFormField(
                controller: controller,
                maxLines: 3,
                decoration: const InputDecoration(labelText: "Comment (optional)"),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          FilledButton(
            onPressed: () async {
              try {
                await _productService.submitSellerRating(
                  sellerId: product.sellerId,
                  userId: user.id,
                  userName: user.name,
                  rating: rating.value,
                  comment: controller.text,
                );
                if (context.mounted) Navigator.pop(context, true);
              } catch (e) {
                if (context.mounted) showAppSnackBar(context, e.toString().replaceFirst("Exception: ", ""), error: true);
              }
            },
            child: const Text("Submit"),
          ),
        ],
      ),
    );
    if (saved == true && mounted) showAppSnackBar(context, "Seller rating saved.");
  }

  @override
  Widget build(BuildContext context) {
    final uid = _auth.auth.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text("Product details")),
      body: StreamBuilder<Product?>(
        stream: _productService.watchProduct(widget.productId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const LoadingView();
          if (snapshot.hasError) return EmptyView(icon: Icons.error_outline, title: "Couldn't load product", message: "${snapshot.error}");
          final product = snapshot.data;
          if (product == null) return const EmptyView(icon: Icons.shopping_bag_outlined, title: "Product not found", message: "This product may have been removed.");
          return StreamBuilder<AppUser?>(
            stream: uid == null ? Stream<AppUser?>.value(null) : _auth.watchUser(uid),
            builder: (context, userSnap) {
              final user = userSnap.data;
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  AspectRatio(
                    aspectRatio: 1.1,
                    child: AppNetworkImage(url: product.imageUrl, borderRadius: BorderRadius.circular(20)),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(product.name, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(product.brand, style: const TextStyle(color: AppColors.muted)),
                          ],
                        ),
                      ),
                      Text(formatPrice(product.price), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Color(0xFFF2B66D), size: 20),
                      const SizedBox(width: 4),
                      Text(product.averageRating.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(" (${product.reviewCount} reviews)", style: const TextStyle(color: AppColors.muted)),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: product.inStock ? const Color(0xFFEAF6F1) : const Color(0xFFFBEAEA),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(product.inStock ? "In stock (${product.stock})" : "Out of stock",
                            style: TextStyle(color: product.inStock ? AppColors.success : AppColors.danger, fontWeight: FontWeight.w600, fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _InfoRow(label: "Category", value: product.category),
                  _InfoRow(label: "Seller", value: product.sellerName.isEmpty ? "BabyShopHub" : product.sellerName),
                  const SizedBox(height: 12),
                  Text("Description", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text(product.description.isEmpty ? "No description available." : product.description, style: const TextStyle(color: AppColors.muted, height: 1.5)),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: (!product.inStock || _adding) ? null : () => _addToCart(product),
                    icon: _adding ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.shopping_bag_outlined),
                    label: Text(product.inStock ? "Add to Cart" : "Out of Stock"),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(child: Text("Customer reviews", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                      TextButton(
                        onPressed: () async {
                          if (uid == null || user == null) return;
                          final existing = await _productService.getUserReview(product.id, uid);
                          if (mounted) _showReviewDialog(product, user, existing);
                        },
                        child: const Text("Write / Edit"),
                      ),
                    ],
                  ),
                  StreamBuilder<List<ProductReview>>(
                    stream: _productService.watchProductReviews(product.id),
                    builder: (context, snap) {
                      final reviews = snap.data ?? [];
                      if (snap.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
                      if (reviews.isEmpty) return const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text("No reviews yet. Be the first to review this product.", style: TextStyle(color: AppColors.muted)));
                      return Column(children: reviews.map((r) => _ReviewTile(name: r.userName, rating: r.rating, comment: r.comment)).toList());
                    },
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(child: Text("Seller", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
                      TextButton(onPressed: () => _showSellerRatingDialog(product, user), child: const Text("Rate seller")),
                    ],
                  ),
                  _SellerCard(sellerId: product.sellerId, sellerName: product.sellerName, service: _productService),
                  const SizedBox(height: 24),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(width: 90, child: Text(label, style: const TextStyle(color: AppColors.muted))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final String name;
  final double rating;
  final String comment;
  const _ReviewTile({required this.name, required this.rating, required this.comment});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600))),
              const Icon(Icons.star_rounded, size: 16, color: Color(0xFFF2B66D)),
              const SizedBox(width: 2),
              Text(rating.toStringAsFixed(1), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 6),
          Text(comment, style: const TextStyle(color: AppColors.muted, height: 1.4)),
        ],
      ),
    );
  }
}

class _SellerCard extends StatelessWidget {
  final String sellerId;
  final String sellerName;
  final ProductService service;
  const _SellerCard({required this.sellerId, required this.sellerName, required this.service});

  @override
  Widget build(BuildContext context) {
    if (sellerId.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
        child: Text(sellerName.isEmpty ? "BabyShopHub" : sellerName),
      );
    }
    return StreamBuilder<Map<String, dynamic>?>(
      stream: service.watchSeller(sellerId),
      builder: (context, snap) {
        final data = snap.data;
        final name = (data?["name"] ?? (sellerName.isNotEmpty ? sellerName : "BabyShopHub Seller")) as String;
        final avg = ((data?["averageRating"] ?? 0.0) as num).toDouble();
        final count = (data?["ratingCount"] ?? 0) as int;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
          child: Row(
            children: [
              const CircleAvatar(backgroundColor: Color(0xFFF2D8D5), child: Icon(Icons.storefront_outlined, color: AppColors.primaryDark)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(count == 0 ? "No seller ratings yet" : "${avg.toStringAsFixed(1)} average • $count rating(s)", style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                ]),
              ),
            ],
          ),
        );
      },
    );
  }
}





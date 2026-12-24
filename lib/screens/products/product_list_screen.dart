import "package:flutter/material.dart";
import "../../core/constants.dart";
import "../../core/utils.dart";
import "../../models/product.dart";
import "../../services/auth_service.dart";
import "../../services/cart_service.dart";
import "../../services/product_service.dart";
import "../../widgets/common_widgets.dart";
import "../../widgets/product_card.dart";
import "product_detail_screen.dart";

class ProductListScreen extends StatefulWidget {
  final String? category;
  final String? initialQuery;
  final bool featuredOnly;
  final bool popularOnly;
  final ProductService? productService;
  final CartService? cartService;
  final AuthService? authService;
  final String? userId;
  const ProductListScreen({super.key, this.category, this.initialQuery, this.featuredOnly = false, this.popularOnly = false, this.productService, this.cartService, this.authService, this.userId});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  late ProductService _service;
  late final TextEditingController _search;
  String _category = 'All';

  @override
  void initState() {
    super.initState();
    _service = widget.productService ?? ProductService();
    _search = TextEditingController(text: widget.initialQuery ?? '');
    _category = widget.category ?? 'All';
  }

  @override
  void didUpdateWidget(covariant ProductListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productService != widget.productService && widget.productService != null) {
      _service = widget.productService!;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _addToCart(Product product) async {
    String? uid = widget.userId;
    if (uid == null) {
      try { uid = (widget.authService ?? AuthService()).auth.currentUser?.uid; } catch (_) {}
    }
    if (uid == null) {
      if (mounted) showAppSnackBar(context, "Please sign in to add items to your cart.", error: true);
      return;
    }
    try {
      final cart = widget.cartService ?? CartService();
      await cart.addToCart(uid: uid, product: product);
      if (mounted) showAppSnackBar(context, "${product.name} added to cart.");
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString().replaceFirst("Exception: ", ""), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.featuredOnly
        ? 'Featured Products'
        : widget.popularOnly
            ? 'Popular Products'
            : (_category != 'All' ? _category : 'All Products');
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                hintText: 'Search by name, brand, or category',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _search.clear()),
                      )
                    : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _category == 'All',
                    onSelected: (_) => setState(() => _category = 'All'),
                  ),
                ),
                ...AppConstants.categories.map((c) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c),
                        selected: _category == c,
                        onSelected: (_) => setState(() => _category = c),
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<Product>>(
              stream: _service.watchProducts(category: _category == 'All' ? null : _category, search: _search.text),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView(message: 'Loading products...');
                }
                if (snapshot.hasError) {
                  return EmptyView(icon: Icons.error_outline, title: 'Could not load products', message: '${snapshot.error}');
                }
                var items = snapshot.data ?? [];
                if (widget.featuredOnly) items = items.where((p) => p.featured).toList();
                if (widget.popularOnly) items = items.where((p) => p.isPopular).toList();
                if (items.isEmpty) {
                  return const EmptyView(
                    icon: Icons.search_off_rounded,
                    title: 'No products found',
                    message: 'Try a different search term or category.',
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.72,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final p = items[i];
                    return ProductCard(
                      name: p.name,
                      price: formatPrice(p.price),
                      imageUrl: p.imageUrl,
                      rating: p.averageRating,
                      subtitle: p.brand,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: p.id))),
                      onAddToCart: () => _addToCart(p),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}


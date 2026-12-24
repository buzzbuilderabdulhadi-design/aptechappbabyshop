import "package:flutter/material.dart";
import "../../core/constants.dart";
import "../../core/utils.dart";
import "../../models/app_user.dart";
import "../../models/product.dart";
import "../../services/cart_service.dart";
import "../../services/product_service.dart";
import "../../widgets/common_widgets.dart";
import "../../widgets/product_card.dart";
import "../../widgets/section_header.dart";
import "../products/product_detail_screen.dart";
import "../products/product_list_screen.dart";

class HomeTab extends StatefulWidget {
  final AppUser user;
  final ProductService? productService;
  final CartService? cartService;
  const HomeTab({super.key, required this.user, this.productService, this.cartService});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final _searchController = TextEditingController();
  late ProductService _productService;

  @override
  void initState() {
    super.initState();
    _productService = widget.productService ?? ProductService();
  }

  @override
  void didUpdateWidget(covariant HomeTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productService != widget.productService && widget.productService != null) {
      _productService = widget.productService!;
    }
  }
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openSearch() {
    final q = _searchController.text.trim();
    Navigator.push(context, MaterialPageRoute(builder: (_) => ProductListScreen(initialQuery: q)));
  }

  void _openCategory(String category) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ProductListScreen(category: category)));
  }

  Future<void> _addToCart(Product product) async {
    try {
      await (widget.cartService ?? CartService()).addToCart(uid: widget.user.id, product: product);
      if (mounted) showAppSnackBar(context, "${product.name} added to cart.");
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString().replaceFirst("Exception: ", ""), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async => setState(() {}),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFF2D8D5), borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.child_care_rounded, color: AppColors.primaryDark),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(AppConstants.appName, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                      Text("Hello, ${widget.user.name.split(' ').first}", style: const TextStyle(color: AppColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search by name, brand, or category",
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward_rounded), onPressed: _openSearch),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _openSearch(),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 20),
            SectionHeader(
              title: "Categories",
              actionLabel: "See all",
              onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductListScreen())),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: AppConstants.categories.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final cat = AppConstants.categories[i];
                  return ActionChip(
                    label: Text(cat),
                    onPressed: () => _openCategory(cat),
                    avatar: Icon(_categoryIcon(cat), size: 18, color: AppColors.primaryDark),
                  );
                },
              ),
            ),
            const SizedBox(height: 22),
            if (_query.trim().isNotEmpty) ...[
              SectionHeader(title: "Search results", actionLabel: "Open", onAction: _openSearch),
              const SizedBox(height: 10),
              _ProductHorizontalList(stream: _productService.watchProducts(search: _query), onAddToCart: _addToCart),
              const SizedBox(height: 22),
            ],
            SectionHeader(title: "Featured products", actionLabel: "View all", onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductListScreen(featuredOnly: true)))),
            const SizedBox(height: 10),
            _ProductHorizontalList(stream: _productService.watchFeatured(), onAddToCart: _addToCart),
            const SizedBox(height: 22),
            SectionHeader(title: "New arrivals", actionLabel: "View all", onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductListScreen()))),
            const SizedBox(height: 10),
            _ProductHorizontalList(stream: _productService.watchProducts(), onAddToCart: _addToCart),
            const SizedBox(height: 22),
            SectionHeader(title: "Popular picks", actionLabel: "View all", onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductListScreen(popularOnly: true)))),
            const SizedBox(height: 10),
            _ProductHorizontalList(stream: _productService.watchPopular(), onAddToCart: _addToCart),
          ],
        ),
      ),
    );
  }

  IconData _categoryIcon(String cat) {
    switch (cat) {
      case 'Diapers':
        return Icons.baby_changing_station;
      case 'Baby Food':
        return Icons.restaurant_outlined;
      case 'Baby Clothing':
        return Icons.checkroom_outlined;
      case 'Toys':
        return Icons.toys_outlined;
      default:
        return Icons.category_outlined;
    }
  }
}

class _ProductHorizontalList extends StatelessWidget {
  final Stream<List<Product>> stream;
  final Future<void> Function(Product)? onAddToCart;
  const _ProductHorizontalList({required this.stream, this.onAddToCart});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 250,
      child: StreamBuilder<List<Product>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView(message: "Loading products...");
          }
          if (snapshot.hasError) {
            return Center(child: Text("Couldn't load products. ${snapshot.error}", style: const TextStyle(color: AppColors.muted)));
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const EmptyView(icon: Icons.shopping_bag_outlined, title: "No products yet", message: "Products added by the admin will appear here.");
          }
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length > 10 ? 10 : items.length,
            separatorBuilder: (context, index) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final p = items[i];
              return SizedBox(
                width: 170,
                child: ProductCard(
                  name: p.name,
                  price: formatPrice(p.price),
                  imageUrl: p.imageUrl,
                  rating: p.averageRating,
                  subtitle: p.brand,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: p.id))),
                  onAddToCart: onAddToCart == null ? null : () => onAddToCart!(p),
                ),
              );
            },
          );
        },
      ),
    );
  }
}





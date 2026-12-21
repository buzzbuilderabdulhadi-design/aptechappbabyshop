import "package:flutter/material.dart";
import "../../core/constants.dart";
import "../../core/utils.dart";
import "../../models/cart_item.dart";
import "../../services/auth_service.dart";
import "../../services/cart_service.dart";
import "../../widgets/common_widgets.dart";
import "../checkout/checkout_screen.dart";

class CartScreen extends StatelessWidget {
  final bool embedded;
  final AuthService? authService;
  final CartService? cartService;
  final String? userId;
  const CartScreen({super.key, this.embedded = false, this.authService, this.cartService, this.userId});

  @override
  Widget build(BuildContext context) {
    final auth = authService;
    final cart = cartService ?? CartService();
    String? uid = userId;
    if (uid == null && auth != null) {
      try { uid = auth.auth.currentUser?.uid; } catch (_) {}
    } else if (uid == null) {
      try { uid = AuthService().auth.currentUser?.uid; } catch (_) {}
    }
    if (uid == null) {
      final signInRequired = const EmptyView(icon: Icons.lock_outline, title: "Sign in required", message: "Please sign in to view your cart.");
      return embedded
          ? SafeArea(child: Column(children: [const _EmbeddedHeader(title: "My Cart"), Expanded(child: signInRequired)]))
          : Scaffold(appBar: AppBar(title: const Text("My Cart")), body: signInRequired);
    }
    final safeUid = uid;
    final body = StreamBuilder<List<CartItem>>(
            stream: cart.watchCart(safeUid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const LoadingView(message: "Loading cart...");
              if (snapshot.hasError) return EmptyView(icon: Icons.error_outline, title: "Couldn't load cart", message: "${snapshot.error}");
              final items = snapshot.data ?? [];
              if (items.isEmpty) {
                return const EmptyView(icon: Icons.shopping_bag_outlined, title: "Your cart is empty", message: "Browse products and add your favorites to the cart.");
              }
              final subtotal = items.fold<double>(0, (s, i) => s + i.lineTotal);
              return Column(
                children: [
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: items.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final item = items[i];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppNetworkImage(url: item.imageUrl, width: 84, height: 84, borderRadius: BorderRadius.circular(10)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 2),
                                    Text(item.brand, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                                    const SizedBox(height: 6),
                                    Text(formatPrice(item.price), style: const TextStyle(fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        _QtyButton(
                                          icon: Icons.remove,
                                          onPressed: () async {
                                            try {
                                              await cart.updateQuantity(uid: safeUid, item: item, newQuantity: item.quantity - 1);
                                            } catch (e) {
                                              if (context.mounted) showAppSnackBar(context, e.toString().replaceFirst("Exception: ", ""), error: true);
                                            }
                                          },
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 12),
                                          child: Text("${item.quantity}", style: const TextStyle(fontWeight: FontWeight.w600)),
                                        ),
                                        _QtyButton(
                                          icon: Icons.add,
                                          onPressed: () async {
                                            try {
                                              await cart.updateQuantity(uid: safeUid, item: item, newQuantity: item.quantity + 1);
                                            } catch (e) {
                                              if (context.mounted) showAppSnackBar(context, e.toString().replaceFirst("Exception: ", ""), error: true);
                                            }
                                          },
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          onPressed: () async {
                                            final ok = await confirmDialog(context, title: "Remove item", message: "Remove ${item.name} from your cart?");
                                            if (ok) await cart.removeItem(uid: safeUid, itemId: item.id);
                                          },
                                          icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                          tooltip: "Remove",
                                        ),
                                      ],
                                    ),
                                    if (item.quantity > item.stock)
                                      const Padding(
                                        padding: EdgeInsets.only(top: 4),
                                        child: Text("Quantity exceeds available stock.", style: TextStyle(color: AppColors.danger, fontSize: 12)),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                    decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.border))),
                    child: SafeArea(
                      top: false,
                      child: Column(
                        children: [
                          _SummaryRow(label: "Subtotal", value: formatPrice(subtotal)),
                          const SizedBox(height: 6),
                          const _SummaryRow(label: "Delivery", value: "Free"),
                          const Divider(height: 20),
                          _SummaryRow(label: "Total", value: formatPrice(subtotal), bold: true),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const CheckoutScreen()));
                            },
                            child: const Text("Proceed to checkout"),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          );

    if (embedded) {
      return SafeArea(child: Column(children: [const _EmbeddedHeader(title: "My Cart"), Expanded(child: body)]));
    }
    return Scaffold(appBar: AppBar(title: const Text("My Cart")), body: body);
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  const _QtyButton({required this.icon, required this.onPressed});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, size: 18),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _SummaryRow({required this.label, required this.value, this.bold = false});
  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500, fontSize: bold ? 16 : 14, color: bold ? AppColors.text : AppColors.muted);
    return Row(children: [Text(label, style: style), const Spacer(), Text(value, style: style.copyWith(color: AppColors.text))]);
  }
}

class _EmbeddedHeader extends StatelessWidget {
  final String title;
  const _EmbeddedHeader({required this.title});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Align(alignment: Alignment.centerLeft, child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
    );
  }
}





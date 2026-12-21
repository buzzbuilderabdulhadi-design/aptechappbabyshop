import "package:flutter/material.dart";
import "../../core/constants.dart";
import "../../core/utils.dart";
import "../../models/order_model.dart";
import "../../services/auth_service.dart";
import "../../services/order_service.dart";
import "../../widgets/common_widgets.dart";
import "order_detail_screen.dart";
import "package:intl/intl.dart";

class OrdersScreen extends StatelessWidget {
  final bool embedded;
  final AuthService? authService;
  final OrderService? orderService;
  final String? userId;
  const OrdersScreen({super.key, this.embedded = false, this.authService, this.orderService, this.userId});

  @override
  Widget build(BuildContext context) {
    final auth = authService;
    final service = orderService ?? OrderService();
    String? uid = userId;
    if (uid == null && auth != null) {
      try { uid = auth.auth.currentUser?.uid; } catch (_) {}
    } else if (uid == null) {
      try { uid = AuthService().auth.currentUser?.uid; } catch (_) {}
    }
    final body = uid == null
        ? const EmptyView(icon: Icons.lock_outline, title: "Sign in required", message: "Please sign in to view your orders.")
        : StreamBuilder<List<OrderModel>>(
            stream: service.watchUserOrders(uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const LoadingView(message: "Loading orders...");
              if (snapshot.hasError) return EmptyView(icon: Icons.error_outline, title: "Couldn't load orders", message: "${snapshot.error}");
              final orders = snapshot.data ?? [];
              if (orders.isEmpty) {
                return const EmptyView(icon: Icons.receipt_long_outlined, title: "No orders yet", message: "Your placed orders will appear here.");
              }
              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: orders.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final o = orders[i];
                  final date = o.createdAt == null ? '' : DateFormat('MMM d, yyyy • h:mm a').format(o.createdAt!);
                  return InkWell(
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.id, orderService: service))),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text("Order #${o.id.substring(0, o.id.length > 8 ? 8 : o.id.length).toUpperCase()}", style: const TextStyle(fontWeight: FontWeight.w700))),
                              _StatusChip(status: o.status),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(date, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                          const SizedBox(height: 10),
                          Text("${o.items.length} item(s) • ${formatPrice(o.total)}", style: const TextStyle(fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );

    if (embedded) {
      return SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 8), child: Align(alignment: Alignment.centerLeft, child: Text("My Orders", style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)))),
        Expanded(child: body),
      ]));
    }
    return Scaffold(appBar: AppBar(title: const Text("My Orders")), body: body);
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});
  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (status) {
      case 'Delivered':
        bg = const Color(0xFFEAF6F1); fg = AppColors.success; break;
      case 'Cancelled':
        bg = const Color(0xFFFBEAEA); fg = AppColors.danger; break;
      case 'Shipped':
      case 'Out for Delivery':
        bg = const Color(0xFFEFF5FF); fg = const Color(0xFF5B7DCB); break;
      default:
        bg = const Color(0xFFF8F1E8); fg = const Color(0xFFB07A3A);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(status, style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 12)),
    );
  }
}





import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "../../core/constants.dart";
import "../../core/utils.dart";
import "../../models/order_model.dart";
import "../../services/order_service.dart";
import "../../widgets/common_widgets.dart";
import "../orders/order_detail_screen.dart";

class AdminOrdersScreen extends StatelessWidget {
  const AdminOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = OrderService();
    return Scaffold(
      appBar: AppBar(title: const Text("Manage orders")),
      body: StreamBuilder<List<OrderModel>>(
        stream: service.watchAllOrders(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const LoadingView();
          if (snapshot.hasError) return EmptyView(icon: Icons.error_outline, title: "Couldn't load orders", message: "${snapshot.error}");
          final orders = snapshot.data ?? [];
          if (orders.isEmpty) return const EmptyView(icon: Icons.receipt_long_outlined, title: "No orders yet", message: "Customer orders will appear here.");
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final o = orders[i];
              final date = o.createdAt == null ? '' : DateFormat('MMM d, yyyy • h:mm a').format(o.createdAt!);
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text("Order #${o.id.substring(0, o.id.length > 8 ? 8 : o.id.length).toUpperCase()}", style: const TextStyle(fontWeight: FontWeight.w700))),
                    Text(formatPrice(o.total), style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                  const SizedBox(height: 4),
                  Text("${o.userName} • ${o.userEmail}", style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  Text(date, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  const SizedBox(height: 10),
                  Row(children: [
                    const Text("Status:", style: TextStyle(color: AppColors.muted)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: AppConstants.orderStatuses.contains(o.status) ? o.status : 'Pending',
                        items: AppConstants.orderStatuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                        onChanged: (v) async {
                          if (v == null || v == o.status) return;
                          try {
                            await service.updateOrderStatus(o.id, v);
                            if (context.mounted) showAppSnackBar(context, "Order status updated.");
                          } catch (e) {
                            if (context.mounted) showAppSnackBar(context, "Failed to update: $e", error: true);
                          }
                        },
                        decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.id))), icon: const Icon(Icons.visibility_outlined, size: 18), label: const Text("View details")),
                  ),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}



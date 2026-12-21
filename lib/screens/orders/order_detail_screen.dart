import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "../../core/constants.dart";
import "../../core/utils.dart";
import "../../models/order_model.dart";
import "../../services/order_service.dart";
import "../../widgets/common_widgets.dart";

class OrderDetailScreen extends StatelessWidget {
  final String orderId;
  final OrderService? orderService;
  const OrderDetailScreen({super.key, required this.orderId, this.orderService});

  @override
  Widget build(BuildContext context) {
    final service = orderService ?? OrderService();
    return Scaffold(
      appBar: AppBar(title: const Text("Order details")),
      body: StreamBuilder<OrderModel?>(
        stream: service.watchOrder(orderId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const LoadingView(message: "Loading order...");
          if (snapshot.hasError) return EmptyView(icon: Icons.error_outline, title: "Couldn't load order", message: "${snapshot.error}");
          final order = snapshot.data;
          if (order == null) return const EmptyView(icon: Icons.receipt_long_outlined, title: "Order not found", message: "This order may have been removed.");
          final date = order.createdAt == null ? '-' : DateFormat('MMM d, yyyy • h:mm a').format(order.createdAt!);
          final addr = order.deliveryAddress;
          final addressText = [addr['label'], addr['line1'], addr['line2'], addr['city'], addr['state'], addr['postalCode']]
              .where((e) => e != null && e.toString().trim().isNotEmpty)
              .join(', ');
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _CardBlock(
                title: "Order status",
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text("Order #${order.id}", style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text("Placed on $date", style: const TextStyle(color: AppColors.muted)),
                  const SizedBox(height: 14),
                  _StatusTimeline(current: order.status),
                ]),
              ),
              const SizedBox(height: 14),
              _CardBlock(
                title: "Items",
                child: Column(
                  children: order.items.map((item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        AppNetworkImage(url: item.imageUrl, width: 56, height: 56, borderRadius: BorderRadius.circular(10)),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text("Qty: ${item.quantity}", style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                        ])),
                        Text(formatPrice(item.lineTotal), style: const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  )).toList(),
                ),
              ),
              const SizedBox(height: 14),
              _CardBlock(
                title: "Delivery information",
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(addressText.isEmpty ? 'No address' : addressText),
                  if ((addr['phone'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text("Phone: ${addr['phone']}", style: const TextStyle(color: AppColors.muted)),
                  ],
                ]),
              ),
              const SizedBox(height: 14),
              _CardBlock(
                title: "Payment & total",
                child: Column(children: [
                  _row("Payment method", order.paymentMethod),
                  const SizedBox(height: 8),
                  _row("Subtotal", formatPrice(order.subtotal)),
                  const Divider(height: 20),
                  _row("Total", formatPrice(order.total), bold: true),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Row(children: [
      Expanded(child: Text(label, style: TextStyle(color: bold ? AppColors.text : AppColors.muted, fontWeight: bold ? FontWeight.w700 : FontWeight.w500))),
      Text(value, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w600)),
    ]);
  }
}

class _CardBlock extends StatelessWidget {
  final String title;
  final Widget child;
  const _CardBlock({required this.title, required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 12),
        child,
      ]),
    );
  }
}

class _StatusTimeline extends StatelessWidget {
  final String current;
  const _StatusTimeline({required this.current});

  @override
  Widget build(BuildContext context) {
    const steps = ["Pending", "Confirmed", "Packed", "Shipped", "Out for Delivery", "Delivered"];
    final isCancelled = current == 'Cancelled';
    final currentIndex = steps.indexOf(current);
    return Column(
      children: [
        if (isCancelled)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFBEAEA), borderRadius: BorderRadius.circular(10)),
            child: const Text("This order was cancelled.", style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
          )
        else
          ...List.generate(steps.length, (i) {
            final step = steps[i];
            final done = currentIndex >= i;
            final isLast = i == steps.length - 1;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(children: [
                  Container(
                    width: 22, height: 22,
                    decoration: BoxDecoration(
                      color: done ? AppColors.primary : Colors.white,
                      border: Border.all(color: done ? AppColors.primary : AppColors.border, width: 2),
                      shape: BoxShape.circle,
                    ),
                    child: done ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
                  ),
                  if (!isLast) Container(width: 2, height: 28, color: done ? AppColors.primary : AppColors.border),
                ]),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(step, style: TextStyle(fontWeight: done ? FontWeight.w600 : FontWeight.w400, color: done ? AppColors.text : AppColors.muted)),
                ),
              ],
            );
          }),
      ],
    );
  }
}

import "package:flutter/material.dart";
import "../../core/constants.dart";
import "../orders/order_detail_screen.dart";

class OrderSuccessScreen extends StatelessWidget {
  final String orderId;
  const OrderSuccessScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(color: Color(0xFFEAF6F1), shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, color: AppColors.success, size: 44),
              ),
              const SizedBox(height: 20),
              const Text("Order placed successfully", style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
              const SizedBox(height: 10),
              const Text("Thank you for shopping with BabyShopHub. Your order has been saved and you can track its status in real time.",
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, height: 1.5)),
              const SizedBox(height: 10),
              Text("Order ID: $orderId", style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: orderId))),
                child: const Text("View order"),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Continue shopping"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

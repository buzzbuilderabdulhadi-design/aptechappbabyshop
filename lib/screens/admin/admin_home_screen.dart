import "package:flutter/material.dart";
import "../../core/constants.dart";
import "admin_orders_screen.dart";
import "admin_products_screen.dart";
import "admin_support_screen.dart";
import "admin_users_screen.dart";

class AdminHomeScreen extends StatelessWidget {
  final bool embedded;
  const AdminHomeScreen({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    final content = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!embedded) const SizedBox.shrink(),
        Text("Admin Panel", style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        const Text("Manage products, users, orders, and customer support.", style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 20),
        _AdminCard(
          icon: Icons.inventory_2_outlined,
          title: "Product management",
          subtitle: "Add, edit, delete products and manage inventory",
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminProductsScreen())),
        ),
        _AdminCard(
          icon: Icons.people_outline,
          title: "User management",
          subtitle: "View users, roles, and basic account activity",
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminUsersScreen())),
        ),
        _AdminCard(
          icon: Icons.receipt_long_outlined,
          title: "Order management",
          subtitle: "View orders and update delivery status",
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminOrdersScreen())),
        ),
        _AdminCard(
          icon: Icons.support_agent_outlined,
          title: "Support inquiries",
          subtitle: "Read and respond to customer messages",
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminSupportScreen())),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFFF8F6F2), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
          child: const Text(
            "Note: Admin access must be enforced with Firebase Auth custom claims and Firestore rules. The UI hides admin tools for non-admins, but security rules are the real protection.",
            style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.4),
          ),
        ),
      ],
    );

    if (embedded) return SafeArea(child: content);
    return Scaffold(appBar: AppBar(title: const Text("Admin Panel")), body: content);
  }
}

class _AdminCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _AdminCard({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          onTap: onTap,
          leading: Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFFF6FAF9), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: AppColors.primaryDark)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
        ),
      ),
    );
  }
}


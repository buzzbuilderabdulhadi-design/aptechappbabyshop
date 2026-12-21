import "package:flutter/material.dart";
import "../../core/constants.dart";
import "../../models/app_user.dart";
import "../../services/auth_service.dart";
import "../../widgets/common_widgets.dart";
import "../admin/admin_home_screen.dart";
import "../cart/cart_screen.dart";
import "../orders/orders_screen.dart";
import "../profile/profile_screen.dart";
import "home_screen.dart";
import "package:cloud_firestore/cloud_firestore.dart";

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  final _auth = AuthService();

  @override
  Widget build(BuildContext context) {
    final uid = _auth.auth.currentUser?.uid;
    if (uid == null) {
      return const Scaffold(body: LoadingView(message: "Loading account..."));
    }
    return StreamBuilder<AppUser?>(
      stream: _auth.watchUser(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingView(message: "Loading your profile..."));
        }
        final user = snapshot.data;
        if (user == null) {
          final fallback = AppUser(id: uid, name: _auth.auth.currentUser?.displayName ?? "User", email: _auth.auth.currentUser?.email ?? "", role: "user");
          return _buildShell(context, fallback);
        }
        return _buildShell(context, user);
      },
    );
  }

  Widget _buildShell(BuildContext context, AppUser user) {
    return FutureBuilder(
      future: _auth.auth.currentUser?.getIdTokenResult(),
      builder: (context, tokenSnap) {
        final claims = tokenSnap.data?.claims ?? {};
        final disabledByClaim = claims['disabled'] == true;
        return _ShellScaffold(user: user, auth: _auth, index: _index, onIndex: (i) => setState(() => _index = i), disabledByClaim: disabledByClaim);
      },
    );
  }
}

class _ShellScaffold extends StatelessWidget {
  final AppUser user;
  final AuthService auth;
  final int index;
  final ValueChanged<int> onIndex;
  final bool disabledByClaim;
  const _ShellScaffold({required this.user, required this.auth, required this.index, required this.onIndex, required this.disabledByClaim});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').doc(user.id).snapshots(),
      builder: (context, snap) {
        final data = snap.data?.data();
        final disabledByDoc = data?['disabled'] == true;
        if (disabledByClaim || disabledByDoc) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.block, color: AppColors.danger, size: 48),
                    const SizedBox(height: 12),
                    const Text('This account has been disabled. Please contact support.', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(onPressed: () => auth.logout(), child: const Text('Sign out')),
                  ],
                ),
              ),
            ),
          );
        }

        final pages = [
          HomeTab(user: user),
          const CartScreen(embedded: true),
          const OrdersScreen(embedded: true),
          ProfileScreen(user: user),
          if (user.isAdmin) const AdminHomeScreen(embedded: true),
        ];

        final items = [
          const BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home_rounded), label: "Home"),
          const BottomNavigationBarItem(icon: Icon(Icons.shopping_bag_outlined), activeIcon: Icon(Icons.shopping_bag), label: "Cart"),
          const BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), activeIcon: Icon(Icons.receipt_long), label: "Orders"),
          const BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: "Profile"),
          if (user.isAdmin)
            const BottomNavigationBarItem(icon: Icon(Icons.admin_panel_settings_outlined), activeIcon: Icon(Icons.admin_panel_settings), label: "Admin"),
        ];

        final safeIndex = index >= pages.length ? 0 : index;
        return Scaffold(
          body: pages[safeIndex],
          bottomNavigationBar: NavigationBar(
            selectedIndex: safeIndex,
            onDestinationSelected: onIndex,
            backgroundColor: Colors.white,
            indicatorColor: AppColors.accent,
            destinations: items
                .map((e) => NavigationDestination(icon: e.icon, selectedIcon: e.activeIcon, label: e.label!))
                .toList(),
          ),
        );
      },
    );
  }
}

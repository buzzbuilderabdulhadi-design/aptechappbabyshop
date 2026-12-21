import "package:flutter/material.dart";
import "../../core/constants.dart";
import "../../core/utils.dart";
import "../../services/admin_service.dart";
import "../../widgets/common_widgets.dart";

class AdminUsersScreen extends StatelessWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = AdminService();
    return Scaffold(
      appBar: AppBar(title: const Text("Manage users")),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: service.watchUsers(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const LoadingView();
          if (snapshot.hasError) return EmptyView(icon: Icons.error_outline, title: "Couldn't load users", message: "${snapshot.error}");
          final users = snapshot.data ?? [];
          if (users.isEmpty) return const EmptyView(icon: Icons.people_outline, title: "No users found", message: "Registered users will appear here.");
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: users.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final u = users[i];
              final name = (u['name'] ?? 'User') as String;
              final email = (u['email'] ?? '') as String;
              final role = (u['role'] ?? 'user') as String;
              final disabled = (u['disabled'] ?? false) as bool;
              final uid = (u['id'] ?? '') as String;
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    CircleAvatar(backgroundColor: const Color(0xFFF2D8D5), child: Text(initialsFromName(name), style: const TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w700))),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(email, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ])),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: role == 'admin' ? const Color(0xFFEFF5FF) : const Color(0xFFF6F7F7), borderRadius: BorderRadius.circular(20)), child: Text(role, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: role == 'admin' ? const Color(0xFF5B7DCB) : AppColors.muted))),
                  ]),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    OutlinedButton(
                      onPressed: () async {
                        final next = role == 'admin' ? 'user' : 'admin';
                        final ok = await confirmDialog(context, title: "Change role", message: "Change $name's role to '$next'? This updates Firebase custom claims via a secure Cloud Function.");
                        if (!ok) return;
                        try {
                          await service.updateUserRole(uid, next);
                          if (context.mounted) showAppSnackBar(context, "User role updated.");
                        } catch (e) {
                          if (context.mounted) showAppSnackBar(context, "Failed: $e", error: true);
                        }
                      },
                      child: Text(role == 'admin' ? "Make user" : "Make admin"),
                    ),
                    OutlinedButton(
                      onPressed: () async {
                        final next = !disabled;
                        final ok = await confirmDialog(context, title: next ? "Disable account" : "Enable account", message: next ? "Disable this account? This uses a secure Cloud Function (Firebase Admin SDK) and blocks sign-in/access." : "Enable this account?");
                        if (!ok) return;
                        try {
                          await service.updateUserDisabled(uid, next);
                          if (context.mounted) showAppSnackBar(context, "User status updated.");
                        } catch (e) {
                          if (context.mounted) showAppSnackBar(context, "Failed: $e", error: true);
                        }
                      },
                      child: Text(disabled ? "Enable account" : "Disable account"),
                    ),
                  ]),
                  if (disabled) const Padding(padding: EdgeInsets.only(top: 8), child: Text("Account disabled.", style: TextStyle(color: AppColors.danger, fontSize: 12))),
                  const SizedBox(height: 6),
                  Text("UID: $uid", style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}

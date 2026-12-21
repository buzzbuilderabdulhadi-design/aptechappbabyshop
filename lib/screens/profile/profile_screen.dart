import "package:flutter/material.dart";
import "../../core/constants.dart";
import "../../core/utils.dart";
import "../../models/app_user.dart";
import "../../services/auth_service.dart";
import "../support/support_screen.dart";
import "address_book_screen.dart";
import "payment_methods_screen.dart";

class ProfileScreen extends StatelessWidget {
  final AppUser user;
  final AuthService? authService;
  const ProfileScreen({super.key, required this.user, this.authService});

  @override
  Widget build(BuildContext context) {
    final auth = authService ?? AuthService();
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text("My Profile", style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFFF2D8D5),
                  child: Text(initialsFromName(user.name), style: const TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(user.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 2),
                    Text(user.email, style: const TextStyle(color: AppColors.muted)),
                    if (user.phone != null && user.phone!.isNotEmpty) Text(user.phone!, style: const TextStyle(color: AppColors.muted)),
                  ]),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditProfileScreen(user: user))),
                  tooltip: "Edit profile",
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _MenuTile(icon: Icons.location_on_outlined, title: "Delivery addresses", subtitle: "Add, edit, and remove saved addresses", onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddressBookScreen()))),
          _MenuTile(icon: Icons.credit_card_outlined, title: "Payment methods", subtitle: "Manage dummy payment preferences", onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentMethodsScreen()))),
          _MenuTile(icon: Icons.support_agent_outlined, title: "Customer support", subtitle: "Submit inquiries and feedback", onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen()))),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              final ok = await confirmDialog(context, title: "Logout", message: "Are you sure you want to log out?", confirmLabel: "Logout");
              if (ok) await auth.logout();
            },
            icon: const Icon(Icons.logout, color: AppColors.danger),
            label: const Text("Logout", style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _MenuTile({required this.icon, required this.title, required this.subtitle, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          onTap: onTap,
          leading: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: const Color(0xFFF6FAF9), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: AppColors.primaryDark),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
        ),
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  final AppUser user;
  const EditProfileScreen({super.key, required this.user});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  final _auth = AuthService();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.user.name);
    _phone = TextEditingController(text: widget.user.phone ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await _auth.updateProfile(uid: widget.user.id, name: _name.text, phone: _phone.text);
      if (mounted) {
        showAppSnackBar(context, "Profile updated.");
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString().replaceFirst("Exception: ", ""), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit profile")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(controller: _name, decoration: const InputDecoration(labelText: "Full name"), validator: (v) => (v == null || v.trim().length < 2) ? "Enter your name." : null),
              const SizedBox(height: 14),
              TextFormField(controller: _phone, decoration: const InputDecoration(labelText: "Phone number (optional)"), keyboardType: TextInputType.phone),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text("Save changes"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


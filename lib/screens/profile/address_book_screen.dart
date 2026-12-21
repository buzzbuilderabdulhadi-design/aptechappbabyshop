import "package:flutter/material.dart";
import "../../core/constants.dart";
import "../../core/utils.dart";
import "../../models/address.dart";
import "../../services/auth_service.dart";
import "../../services/user_service.dart";
import "../../widgets/common_widgets.dart";

class AddressBookScreen extends StatelessWidget {
  final bool selectMode;
  const AddressBookScreen({super.key, this.selectMode = false});

  @override
  Widget build(BuildContext context) {
    final auth = AuthService();
    final service = UserService();
    final uid = auth.auth.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text("Delivery addresses")),
      floatingActionButton: uid == null
          ? null
          : FloatingActionButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddressFormScreen(uid: uid))),
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.add, color: Colors.white),
            ),
      body: uid == null
          ? const EmptyView(icon: Icons.lock_outline, title: "Sign in required", message: "Please sign in.")
          : StreamBuilder<List<Address>>(
              stream: service.watchAddresses(uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const LoadingView();
                final items = snapshot.data ?? [];
                if (items.isEmpty) return const EmptyView(icon: Icons.location_on_outlined, title: "No saved addresses", message: "Add a delivery address to speed up checkout.");
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final a = items[i];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text(a.label, style: const TextStyle(fontWeight: FontWeight.w700))),
                          if (a.isDefault)
                            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFF2D8D5), borderRadius: BorderRadius.circular(20)), child: const Text("Default", style: TextStyle(fontSize: 11, color: AppColors.primaryDark, fontWeight: FontWeight.w600))),
                        ]),
                        const SizedBox(height: 6),
                        Text(a.summary, style: const TextStyle(color: AppColors.muted)),
                        const SizedBox(height: 4),
                        Text(a.phone, style: const TextStyle(color: AppColors.muted)),
                        const SizedBox(height: 8),
                        Row(children: [
                          TextButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddressFormScreen(uid: uid, address: a))), icon: const Icon(Icons.edit_outlined, size: 18), label: const Text("Edit")),
                          TextButton.icon(
                            onPressed: () async {
                              final ok = await confirmDialog(context, title: "Delete address", message: "Delete this address?");
                              if (ok) await service.deleteAddress(uid, a.id);
                            },
                            icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                            label: const Text("Delete", style: TextStyle(color: AppColors.danger)),
                          ),
                        ]),
                      ]),
                    );
                  },
                );
              },
            ),
    );
  }
}

class AddressFormScreen extends StatefulWidget {
  final String uid;
  final Address? address;
  const AddressFormScreen({super.key, required this.uid, this.address});

  @override
  State<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends State<AddressFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = UserService();
  late final TextEditingController _label;
  late final TextEditingController _line1;
  late final TextEditingController _line2;
  late final TextEditingController _city;
  late final TextEditingController _state;
  late final TextEditingController _postal;
  late final TextEditingController _phone;
  bool _isDefault = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final a = widget.address;
    _label = TextEditingController(text: a?.label ?? 'Home');
    _line1 = TextEditingController(text: a?.line1 ?? '');
    _line2 = TextEditingController(text: a?.line2 ?? '');
    _city = TextEditingController(text: a?.city ?? '');
    _state = TextEditingController(text: a?.state ?? '');
    _postal = TextEditingController(text: a?.postalCode ?? '');
    _phone = TextEditingController(text: a?.phone ?? '');
    _isDefault = a?.isDefault ?? false;
  }

  @override
  void dispose() {
    _label.dispose(); _line1.dispose(); _line2.dispose(); _city.dispose(); _state.dispose(); _postal.dispose(); _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final address = Address(
        id: widget.address?.id ?? '',
        label: _label.text.trim(),
        line1: _line1.text.trim(),
        line2: _line2.text.trim(),
        city: _city.text.trim(),
        state: _state.text.trim(),
        postalCode: _postal.text.trim(),
        phone: _phone.text.trim(),
        isDefault: _isDefault,
      );
      await _service.saveAddress(widget.uid, address);
      if (mounted) { showAppSnackBar(context, "Address saved."); Navigator.pop(context); }
    } catch (e) {
      if (mounted) showAppSnackBar(context, "Failed to save address: $e", error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.address == null ? "Add address" : "Edit address")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Form(
            key: _formKey,
            child: Column(children: [
              TextFormField(controller: _label, decoration: const InputDecoration(labelText: "Label (Home, Work, etc.)"), validator: (v) => v == null || v.trim().isEmpty ? "Label is required." : null),
              const SizedBox(height: 12),
              TextFormField(controller: _line1, decoration: const InputDecoration(labelText: "Address line 1"), validator: (v) => v == null || v.trim().isEmpty ? "Address line 1 is required." : null),
              const SizedBox(height: 12),
              TextFormField(controller: _line2, decoration: const InputDecoration(labelText: "Address line 2 (optional)")),
              const SizedBox(height: 12),
              TextFormField(controller: _city, decoration: const InputDecoration(labelText: "City"), validator: (v) => v == null || v.trim().isEmpty ? "City is required." : null),
              const SizedBox(height: 12),
              TextFormField(controller: _state, decoration: const InputDecoration(labelText: "State/Province"), validator: (v) => v == null || v.trim().isEmpty ? "State is required." : null),
              const SizedBox(height: 12),
              TextFormField(controller: _postal, decoration: const InputDecoration(labelText: "Postal code"), validator: (v) => v == null || v.trim().isEmpty ? "Postal code is required." : null),
              const SizedBox(height: 12),
              TextFormField(controller: _phone, decoration: const InputDecoration(labelText: "Phone number"), keyboardType: TextInputType.phone, validator: (v) => v == null || v.trim().length < 7 ? "Enter a valid phone number." : null),
              const SizedBox(height: 8),
              SwitchListTile(value: _isDefault, onChanged: (v) => setState(() => _isDefault = v), title: const Text("Set as default address"), contentPadding: EdgeInsets.zero),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _saving ? null : _save, child: _saving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text("Save address")),
            ]),
          ),
        ],
      ),
    );
  }
}



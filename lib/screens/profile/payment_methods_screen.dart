import "package:flutter/material.dart";
import "../../core/constants.dart";
import "../../core/utils.dart";
import "../../models/payment_preference.dart";
import "../../services/auth_service.dart";
import "../../services/user_service.dart";
import "../../widgets/common_widgets.dart";

class PaymentMethodsScreen extends StatelessWidget {
  final bool selectMode;
  const PaymentMethodsScreen({super.key, this.selectMode = false});

  @override
  Widget build(BuildContext context) {
    final auth = AuthService();
    final service = UserService();
    final uid = auth.auth.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text("Payment methods")),
      floatingActionButton: uid == null
          ? null
          : FloatingActionButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PaymentMethodFormScreen(uid: uid))),
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.add, color: Colors.white),
            ),
      body: uid == null
          ? const EmptyView(icon: Icons.lock_outline, title: "Sign in required", message: "Please sign in.")
          : StreamBuilder<List<PaymentPreference>>(
              stream: service.watchPaymentMethods(uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const LoadingView();
                final items = snapshot.data ?? [];
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: const Color(0xFFF8F6F2), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                      child: const Text("For this project, payments are simulated. Save only dummy preferences (e.g., card label and last 4 digits). Do not enter real card numbers or CVV.", style: TextStyle(color: AppColors.muted, fontSize: 13)),
                    ),
                    const SizedBox(height: 14),
                    if (items.isEmpty)
                      const EmptyView(icon: Icons.credit_card_outlined, title: "No saved payment methods", message: "Add a dummy payment preference for faster checkout.")
                    else
                      for (final m in items)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                          child: Row(children: [
                            const Icon(Icons.credit_card, color: AppColors.primaryDark),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(m.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(m.display, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                            ])),
                            if (m.isDefault) const Padding(padding: EdgeInsets.only(right: 8), child: Text("Default", style: TextStyle(color: AppColors.primaryDark, fontSize: 12, fontWeight: FontWeight.w600))),
                            IconButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PaymentMethodFormScreen(uid: uid, method: m))), icon: const Icon(Icons.edit_outlined)),
                            IconButton(
                              onPressed: () async {
                                final ok = await confirmDialog(context, title: "Remove payment method", message: "Remove this saved method?");
                                if (ok) await service.deletePaymentMethod(uid, m.id);
                              },
                              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                            ),
                          ]),
                        ),
                  ],
                );
              },
            ),
    );
  }
}

class PaymentMethodFormScreen extends StatefulWidget {
  final String uid;
  final PaymentPreference? method;
  const PaymentMethodFormScreen({super.key, required this.uid, this.method});

  @override
  State<PaymentMethodFormScreen> createState() => _PaymentMethodFormScreenState();
}

class _PaymentMethodFormScreenState extends State<PaymentMethodFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = UserService();
  late final TextEditingController _label;
  late final TextEditingController _last4;
  String _type = 'Dummy Card';
  bool _isDefault = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _label = TextEditingController(text: widget.method?.label ?? 'My Card');
    _last4 = TextEditingController(text: widget.method?.last4 ?? '');
    _type = widget.method?.type ?? 'Dummy Card';
    _isDefault = widget.method?.isDefault ?? false;
  }

  @override
  void dispose() { _label.dispose(); _last4.dispose(); super.dispose(); }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final method = PaymentPreference(
        id: widget.method?.id ?? '',
        type: _type,
        label: _label.text.trim(),
        last4: _type == 'Cash on Delivery' ? '' : _last4.text.trim(),
        isDefault: _isDefault,
      );
      await _service.savePaymentMethod(widget.uid, method);
      if (mounted) { showAppSnackBar(context, "Payment method saved."); Navigator.pop(context); }
    } catch (e) {
      if (mounted) showAppSnackBar(context, "Failed to save: $e", error: true);
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.method == null ? "Add payment method" : "Edit payment method")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(children: [
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: "Method type"),
              items: const [
                DropdownMenuItem(value: "Dummy Card", child: Text("Dummy Card")),
                DropdownMenuItem(value: "Cash on Delivery", child: Text("Cash on Delivery")),
              ],
              onChanged: (v) => setState(() => _type = v ?? 'Dummy Card'),
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _label, decoration: const InputDecoration(labelText: "Label"), validator: (v) => v == null || v.trim().isEmpty ? "Label is required." : null),
            const SizedBox(height: 12),
            if (_type == 'Dummy Card')
              TextFormField(
                controller: _last4,
                decoration: const InputDecoration(labelText: "Last 4 digits (dummy only)"),
                keyboardType: TextInputType.number,
                maxLength: 4,
                validator: (v) {
                  if (_type != 'Dummy Card') return null;
                  if (v == null || v.trim().length != 4) return "Enter 4 digits.";
                  if (int.tryParse(v.trim()) == null) return "Digits only.";
                  return null;
                },
              ),
            SwitchListTile(value: _isDefault, onChanged: (v) => setState(() => _isDefault = v), title: const Text("Set as default"), contentPadding: EdgeInsets.zero),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _saving ? null : _save, child: _saving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text("Save")),
          ]),
        ),
      ),
    );
  }
}


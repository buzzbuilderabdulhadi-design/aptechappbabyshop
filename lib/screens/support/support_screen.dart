import "package:flutter/material.dart";
import "../../core/constants.dart";
import "../../core/utils.dart";
import "../../models/support_request.dart";
import "../../services/auth_service.dart";
import "../../services/user_service.dart";
import "package:intl/intl.dart";

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _message = TextEditingController();
  final _service = UserService();
  final _auth = AuthService();
  bool _sending = false;

  @override
  void dispose() { _subject.dispose(); _message.dispose(); super.dispose(); }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final user = await _auth.getCurrentAppUser();
    final uid = _auth.auth.currentUser?.uid;
    if (uid == null || user == null) return;
    setState(() => _sending = true);
    try {
      await _service.submitSupportRequest(
        userId: uid,
        userName: user.name,
        email: user.email,
        subject: _subject.text,
        message: _message.text,
      );
      _subject.clear();
      _message.clear();
      if (mounted) showAppSnackBar(context, "Your message has been submitted. We'll get back to you soon.");
    } catch (e) {
      if (mounted) showAppSnackBar(context, "Failed to submit: $e", error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = _auth.auth.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text("Customer support")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
            child: Form(
              key: _formKey,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text("Send us a message", style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 6),
                const Text("Report a problem, ask a question, or share feedback.", style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 14),
                TextFormField(controller: _subject, decoration: const InputDecoration(labelText: "Subject"), validator: (v) => (v == null || v.trim().length < 3) ? "Please enter a subject." : null),
                const SizedBox(height: 12),
                TextFormField(controller: _message, decoration: const InputDecoration(labelText: "Message", alignLabelWithHint: true), maxLines: 5, validator: (v) => (v == null || v.trim().length < 10) ? "Please describe your issue (at least 10 characters)." : null),
                const SizedBox(height: 14),
                ElevatedButton(onPressed: _sending ? null : _submit, child: _sending ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text("Submit")),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          Text("My requests", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          if (uid == null)
            const Text("Sign in to see your requests.")
          else
            StreamBuilder<List<SupportRequest>>(
              stream: _service.watchMySupportRequests(uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
                final items = snapshot.data ?? [];
                if (items.isEmpty) return const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text("No support requests yet.", style: TextStyle(color: AppColors.muted)));
                return Column(children: items.map((r) => _SupportTile(req: r)).toList());
              },
            ),
        ],
      ),
    );
  }
}

class _SupportTile extends StatelessWidget {
  final SupportRequest req;
  const _SupportTile({required this.req});
  @override
  Widget build(BuildContext context) {
    final date = req.createdAt == null ? '' : DateFormat('MMM d, yyyy').format(req.createdAt!);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(req.subject, style: const TextStyle(fontWeight: FontWeight.w600))),
          _Status(status: req.status),
        ]),
        const SizedBox(height: 4),
        Text(date, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 8),
        Text(req.message, style: const TextStyle(color: AppColors.muted)),
        if (req.adminResponse.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFF6FAF9), borderRadius: BorderRadius.circular(10)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text("Admin response", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
              const SizedBox(height: 4),
              Text(req.adminResponse, style: const TextStyle(color: AppColors.text)),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _Status extends StatelessWidget {
  final String status;
  const _Status({required this.status});
  @override
  Widget build(BuildContext context) {
    Color bg; Color fg;
    switch (status) {
      case 'Resolved': bg = const Color(0xFFEAF6F1); fg = AppColors.success; break;
      case 'In Progress': bg = const Color(0xFFEFF5FF); fg = const Color(0xFF5B7DCB); break;
      default: bg = const Color(0xFFF8F1E8); fg = const Color(0xFFB07A3A);
    }
    return Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)), child: Text(status, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600)));
  }
}

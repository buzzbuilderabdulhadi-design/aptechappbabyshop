import "package:flutter/material.dart";
import "package:intl/intl.dart";
import "../../core/constants.dart";
import "../../core/utils.dart";
import "../../services/admin_service.dart";
import "../../widgets/common_widgets.dart";

class AdminSupportScreen extends StatelessWidget {
  const AdminSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = AdminService();
    return Scaffold(
      appBar: AppBar(title: const Text("Support inquiries")),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: service.watchSupportRequests(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const LoadingView();
          if (snapshot.hasError) return EmptyView(icon: Icons.error_outline, title: "Couldn't load inquiries", message: "${snapshot.error}");
          final items = snapshot.data ?? [];
          if (items.isEmpty) return const EmptyView(icon: Icons.support_agent_outlined, title: "No inquiries", message: "Customer support messages will appear here.");
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final r = items[i];
              final id = (r['id'] ?? '') as String;
              final subject = (r['subject'] ?? '') as String;
              final message = (r['message'] ?? '') as String;
              final name = (r['userName'] ?? '') as String;
              final email = (r['email'] ?? '') as String;
              final status = (r['status'] ?? 'Open') as String;
              final response = (r['adminResponse'] ?? '') as String;
              final createdAt = r['createdAt'];
              final date = createdAt != null ? DateFormat('MMM d, yyyy • h:mm a').format((createdAt as dynamic).toDate()) : '';
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(subject, style: const TextStyle(fontWeight: FontWeight.w700))),
                    _StatusPill(status: status),
                  ]),
                  const SizedBox(height: 4),
                  Text("$name • $email", style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  if (date.isNotEmpty) Text(date, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  const SizedBox(height: 10),
                  Text(message, style: const TextStyle(color: AppColors.text)),
                  if (response.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: const Color(0xFFF6FAF9), borderRadius: BorderRadius.circular(10)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text("Response", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(response),
                      ]),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.reply_outlined),
                      label: const Text("Respond / Update"),
                      onPressed: () => _showResponseDialog(context, service, id, status, response),
                    ),
                  ),
                ]),
              );
            },
          );
        },
      ),
    );
  }

  void _showResponseDialog(BuildContext context, AdminService service, String id, String currentStatus, String currentResponse) {
    final controller = TextEditingController(text: currentResponse);
    String status = currentStatus;
    final formKey = GlobalKey<FormState>();
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setLocal) {
        return AlertDialog(
          title: const Text("Respond to inquiry"),
          content: Form(
            key: formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                initialValue: const ['Open', 'In Progress', 'Resolved'].contains(status) ? status : 'Open',
                items: const [
                  DropdownMenuItem(value: 'Open', child: Text('Open')),
                  DropdownMenuItem(value: 'In Progress', child: Text('In Progress')),
                  DropdownMenuItem(value: 'Resolved', child: Text('Resolved')),
                ],
                onChanged: (v) => setLocal(() => status = v ?? status),
                decoration: const InputDecoration(labelText: "Status"),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: controller,
                maxLines: 4,
                decoration: const InputDecoration(labelText: "Response", alignLabelWithHint: true),
                validator: (v) => (v == null || v.trim().isEmpty) ? "Please enter a response." : null,
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                try {
                  await service.respondToSupport(requestId: id, response: controller.text, status: status);
                  if (context.mounted) {
                    Navigator.pop(context);
                    showAppSnackBar(context, "Response saved.");
                  }
                } catch (e) {
                  if (context.mounted) showAppSnackBar(context, "Failed: $e", error: true);
                }
              },
              child: const Text("Save"),
            ),
          ],
        );
      }),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill({required this.status});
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




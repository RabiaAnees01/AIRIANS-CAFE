import 'package:material_ui/material_ui.dart';

import '../models/admin_alert_model.dart';
import '../services/cafeteria_service.dart';
import '../theme/app_theme.dart';

class AdminAlertsScreen extends StatelessWidget {
  const AdminAlertsScreen({super.key});

  Future<void> _sendNote(BuildContext context, AdminAlertModel alert) async {
    final controller = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send Note to Vendor'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Note about ${alert.title.toLowerCase()}',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Send Note to Vendor'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!context.mounted || note == null) return;
    if (note.isEmpty) {
      _showMessage(context, 'Enter a note before sending.');
      return;
    }
    try {
      await CafeteriaService.instance.sendVendorNote(
        alertId: alert.id,
        note: note,
      );
      if (context.mounted) _showMessage(context, 'Note sent to vendor.');
    } catch (error) {
      if (context.mounted) _showMessage(context, 'Unable to send note: $error');
    }
  }

  Future<void> _removeAlert(BuildContext context, AdminAlertModel alert) async {
    try {
      await CafeteriaService.instance.removeAlert(alert.id);
      if (context.mounted) _showMessage(context, 'Alert item removed.');
    } catch (error) {
      if (context.mounted) {
        _showMessage(context, 'Unable to remove alert: $error');
      }
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Admin Alerts'),
      ),
      body: SafeArea(
        child: StreamBuilder<List<AdminAlertModel>>(
          stream: CafeteriaService.instance.adminAlerts,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Unable to load alerts: ${snapshot.error}'),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final alerts = snapshot.data!;
            if (alerts.isEmpty) {
              return const Center(child: Text('No active alerts.'));
            }
            return ListView.separated(
              padding: const EdgeInsets.all(18),
              itemCount: alerts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final alert = alerts[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: AppTheme.amber,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                alert.title,
                                style: const TextStyle(
                                  color: AppTheme.navy,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            Text(
                              alert.time,
                              style: const TextStyle(
                                color: AppTheme.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          alert.message,
                          style: const TextStyle(color: AppTheme.ink),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton(
                              onPressed: () => _removeAlert(context, alert),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.navy,
                                side: const BorderSide(color: AppTheme.navy),
                              ),
                              child: const Text('Remove Item'),
                            ),
                            ElevatedButton(
                              onPressed: () => _sendNote(context, alert),
                              child: const Text('Send Note to Vendor'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../models/admin_alert_model.dart';
import '../theme/app_theme.dart';

class AdminAlertsScreen extends StatefulWidget {
  const AdminAlertsScreen({super.key});

  @override
  State<AdminAlertsScreen> createState() => _AdminAlertsScreenState();
}

class _AdminAlertsScreenState extends State<AdminAlertsScreen> {
  final List<AdminAlertModel> _alerts = List.of(AdminAlertModel.samples);

  Future<void> _sendNote(AdminAlertModel alert) async {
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
    if (!mounted || note == null) return;
    if (note.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a note before sending.')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Note sent to vendor.')),
    );
  }

  void _removeAlert(AdminAlertModel alert) {
    setState(() => _alerts.remove(alert));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Alert item removed.')),
    );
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
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: Stack(
              alignment: Alignment.topRight,
              children: [
                const Padding(
                  padding: EdgeInsets.all(10),
                  child: Icon(Icons.notifications_none, color: AppTheme.navy),
                ),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppTheme.amber,
                    shape: BoxShape.circle,
                  ),
                  child: const Text(
                    '2',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _alerts.isEmpty
            ? const Center(child: Text('No active alerts.'))
            : ListView.separated(
                padding: const EdgeInsets.all(18),
                itemCount: _alerts.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final alert = _alerts[index];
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
                                onPressed: () => _removeAlert(alert),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.navy,
                                  side: const BorderSide(color: AppTheme.navy),
                                ),
                                child: const Text('Remove Item'),
                              ),
                              ElevatedButton(
                                onPressed: () => _sendNote(alert),
                                child: const Text('Send Note to Vendor'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

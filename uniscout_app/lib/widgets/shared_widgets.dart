import 'package:flutter/material.dart';
import '../services/api_service.dart';

/// Shared design tokens for the UniScout application.
class UniScoutColors {
  static const Color primary = Color(0xFF4E60FF);
  static const Color primarySoft = Color(0xFFEEF1FF);
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFE2E8F0);
  static const Color ink = Color(0xFF0F172A);
  static const Color muted = Color(0xFF64748B);
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFDC2626);
}

/// Runs an async API action uniformly with snackbar feedback.
Future<bool> runCrudAction(
  BuildContext context,
  Future<Map<String, dynamic>> Function() action, {
  String? fallbackMessage,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final res = await action();
    messenger.showSnackBar(
      SnackBar(
        content: Text((res['message'] as String?) ?? fallbackMessage ?? 'Done'),
        backgroundColor: UniScoutColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
    return true;
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(e.toString().replaceFirst('Exception: ', '')),
        backgroundColor: UniScoutColors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
    return false;
  }
}

enum StatusDomain { event, registration, organization, account }

/// Maps UniScout lifecycle status codes (`A`, `P`, `D`, `R`, `X`, `S`, etc.) to a pill.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.code,
    this.prefix = '',
    this.domain = StatusDomain.event,
  });

  final String code;
  final String prefix;
  final StatusDomain domain;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (domain) {
      StatusDomain.registration => switch (code) {
          'R' => ('Registered', UniScoutColors.primary),
          'A' => ('Attended', UniScoutColors.success),
          'W' => ('Waitlist', UniScoutColors.warning),
          'C' => ('Cancelled', UniScoutColors.danger),
          _ => (code, UniScoutColors.muted),
        },
      StatusDomain.organization => switch (code) {
          'A' => ('Verified', UniScoutColors.success),
          'P' => ('Pending', UniScoutColors.warning),
          'S' => ('Suspended', UniScoutColors.danger),
          'R' => ('Rejected', UniScoutColors.danger),
          _ => (code, UniScoutColors.muted),
        },
      StatusDomain.account => switch (code) {
          'A' => ('Active', UniScoutColors.success),
          'S' => ('Suspended', UniScoutColors.danger),
          'I' => ('Inactive', UniScoutColors.muted),
          _ => (code, UniScoutColors.muted),
        },
      StatusDomain.event => switch (code) {
          'A' => ('Approved', UniScoutColors.success),
          'P' => ('Pending', UniScoutColors.warning),
          'D' => ('Draft', UniScoutColors.muted),
          'R' => ('Rejected', UniScoutColors.danger),
          'C' => ('Completed', UniScoutColors.primary),
          'X' => ('Cancelled', UniScoutColors.danger),
          _ => (code, UniScoutColors.muted),
        },
    };
    final text = prefix.isEmpty ? label : '$prefix: $label';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Reusable dropdown field without deprecated FormField `value:` parameters.
class LabeledDropdown<T> extends StatelessWidget {
  const LabeledDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        filled: true,
        fillColor: Colors.white,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

/// Dialog for configuring the live UniScout PHP API and MySQL database connection.
Future<void> showDbSettingsDialog(
  BuildContext context,
  UniScoutController controller,
) async {
  final urlCtrl = TextEditingController(text: controller.apiUrl);
  final hostCtrl = TextEditingController(text: controller.dbHost);
  final portCtrl = TextEditingController(text: controller.dbPort);
  final userCtrl = TextEditingController(text: controller.dbUser);
  final passCtrl = TextEditingController(text: controller.dbPassword);
  final nameCtrl = TextEditingController(text: controller.dbName);

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Server & Database Settings'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Configure the UniScout PHP API endpoint and MySQL credentials. '
              'Run ./start_backend.sh before connecting.',
              style: TextStyle(fontSize: 12, color: UniScoutColors.muted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(
                labelText: 'Backend API URL',
                hintText: 'http://127.0.0.1:8080/api.php',
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: hostCtrl,
                    decoration: const InputDecoration(labelText: 'MySQL Host'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: portCtrl,
                    decoration: const InputDecoration(labelText: 'Port'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: userCtrl,
                    decoration: const InputDecoration(labelText: 'DB User'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'DB Password'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Database Name'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            controller.updateDbConfig(
              url: urlCtrl.text,
              host: hostCtrl.text,
              port: portCtrl.text,
              user: userCtrl.text,
              password: passCtrl.text,
              database: nameCtrl.text,
            );
            final messenger = ScaffoldMessenger.of(ctx);
            try {
              final msg = await controller.initializeMySqlDatabase();
              if (ctx.mounted) Navigator.of(ctx).pop();
              messenger.showSnackBar(
                SnackBar(
                  content: Text(msg),
                  backgroundColor: UniScoutColors.success,
                ),
              );
            } catch (e) {
              messenger.showSnackBar(
                SnackBar(
                  content: Text(e.toString().replaceFirst('Exception: ', '')),
                  backgroundColor: UniScoutColors.danger,
                ),
              );
            }
          },
          child: const Text('Init Database'),
        ),
        FilledButton(
          onPressed: () async {
            controller.updateDbConfig(
              url: urlCtrl.text,
              host: hostCtrl.text,
              port: portCtrl.text,
              user: userCtrl.text,
              password: passCtrl.text,
              database: nameCtrl.text,
            );
            final messenger = ScaffoldMessenger.of(ctx);
            final ok = controller.currentUser != null
                ? await controller.refreshFromServer()
                : await controller.checkServerHealth();
            if (ok && ctx.mounted) {
              Navigator.of(ctx).pop();
              messenger.showSnackBar(
                SnackBar(
                  content: Text('Connected to ${controller.dbName}!'),
                  backgroundColor: UniScoutColors.success,
                ),
              );
            } else {
              messenger.showSnackBar(
                SnackBar(
                  content: Text(controller.lastError ?? 'Failed to connect'),
                  backgroundColor: UniScoutColors.danger,
                ),
              );
            }
          },
          child: const Text('Connect'),
        ),
      ],
    ),
  );
}

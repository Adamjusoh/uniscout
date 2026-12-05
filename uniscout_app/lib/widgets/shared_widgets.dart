import 'package:flutter/material.dart';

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

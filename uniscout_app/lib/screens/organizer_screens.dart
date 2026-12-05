import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/shared_widgets.dart';

/// Organizer Manage Events: Create, Edit, View Attendees / Check-In, and Cancel.
class OrganizerEventsTab extends StatelessWidget {
  const OrganizerEventsTab({super.key, required this.controller});

  final UniScoutController controller;

  @override
  Widget build(BuildContext context) {
    final oid = controller.currentOrganizerId;
    final orgEvents = controller.events
        .where(
          (e) =>
              (oid.isNotEmpty && e['organizer_id'] == oid) ||
              controller.currentRole == 'admin',
        )
        .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Managed Campus Events',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              FilledButton.icon(
                onPressed: oid.isEmpty
                    ? null
                    : () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                CreateEditEventScreen(controller: controller),
                          ),
                        );
                      },
                style: FilledButton.styleFrom(
                  backgroundColor: UniScoutColors.primary,
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Create Event'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (orgEvents.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('No events created yet.')),
            ),
          ...orgEvents.map((e) {
            final eid = e['event_id'] as String;
            final regCount =
                int.tryParse(e['registered_count']?.toString() ?? '0') ?? 0;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: UniScoutColors.border),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          eid,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: UniScoutColors.primary,
                          ),
                        ),
                        const Spacer(),
                        StatusBadge(
                          code: e['event_status'] as String,
                          domain: StatusDomain.event,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      e['title'] as String,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${e['category_name']} · ${e['event_mode']} · ${e['location']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: UniScoutColors.muted,
                      ),
                    ),
                    Text(
                      'Start: ${e['start_datetime']} · Registered: $regCount / ${e['capacity']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: UniScoutColors.muted,
                      ),
                    ),
                    if ((e['review_remarks'] as String?)?.isNotEmpty == true)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Remarks: ${e['review_remarks']}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: UniScoutColors.muted,
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Edit'),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => CreateEditEventScreen(
                                  controller: controller,
                                  existing: e,
                                ),
                              ),
                            );
                          },
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.people_outline, size: 16),
                          label: Text('Attendees ($regCount)'),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => EventAttendeesScreen(
                                  controller: controller,
                                  event: e,
                                ),
                              ),
                            );
                          },
                        ),
                        if (e['event_status'] != 'X')
                          OutlinedButton.icon(
                            icon: const Icon(Icons.cancel_outlined, size: 16),
                            label: const Text('Cancel'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: UniScoutColors.danger,
                            ),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => CancelEventScreen(
                                    controller: controller,
                                    event: e,
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Live attendee roster and check-in screen for Organizers.
class EventAttendeesScreen extends StatelessWidget {
  const EventAttendeesScreen({
    super.key,
    required this.controller,
    required this.event,
  });

  final UniScoutController controller;
  final Map<String, dynamic> event;

  @override
  Widget build(BuildContext context) {
    final eid = event['event_id'] as String;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final attendees = controller.registrations
            .where((r) => r['event_id'] == eid)
            .toList();
        return Scaffold(
          appBar: AppBar(title: Text('Attendees · ${event['title']}')),
          body: attendees.isEmpty
              ? const Center(
                  child: Text('No participants have registered yet.'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: attendees.length,
                  itemBuilder: (ctx, i) {
                    final r = attendees[i];
                    final status = r['reg_status'] as String;
                    final isAttended = status == 'A';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: UniScoutColors.border),
                      ),
                      child: ListTile(
                        title: Text(
                          (r['participant_name'] as String?) ??
                              (r['participant_id'] as String),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${r['participant_code'] ?? ''} · ${r['registration_id']}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StatusBadge(
                              code: status,
                              domain: StatusDomain.registration,
                            ),
                            if (status == 'R' || status == 'A') ...[
                              const SizedBox(width: 8),
                              IconButton(
                                tooltip: isAttended
                                    ? 'Mark Registered'
                                    : 'Check In (Attended)',
                                icon: Icon(
                                  isAttended
                                      ? Icons.check_circle
                                      : Icons.how_to_reg_outlined,
                                  color: isAttended
                                      ? UniScoutColors.success
                                      : UniScoutColors.primary,
                                ),
                                onPressed: () => runCrudAction(
                                  context,
                                  () => controller.updateRegistrationStatus(
                                    participantId:
                                        r['participant_id'] as String,
                                    eventId: eid,
                                    regStatus: isAttended ? 'R' : 'A',
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

/// Create or Edit a Campus Event with date/time pickers and validation.
class CreateEditEventScreen extends StatefulWidget {
  const CreateEditEventScreen({
    super.key,
    required this.controller,
    this.existing,
  });

  final UniScoutController controller;
  final Map<String, dynamic>? existing;

  @override
  State<CreateEditEventScreen> createState() => _CreateEditEventScreenState();
}

class _CreateEditEventScreenState extends State<CreateEditEventScreen> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _venueCtrl;
  late final TextEditingController _startCtrl;
  late final TextEditingController _endCtrl;
  late final TextEditingController _capacityCtrl;
  late final TextEditingController _deadlineCtrl;
  late String _categoryId;
  late String _mode;
  bool _fikOnly = false;

  bool get _isEdit => widget.existing != null;

  static String _formatSqlDateTime(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
        '${two(dt.hour)}:${two(dt.minute)}:00';
  }

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final defaultStart = DateTime.now().add(const Duration(days: 7));
    final startDt = DateTime(
      defaultStart.year,
      defaultStart.month,
      defaultStart.day,
      9,
      0,
    );
    final endDt = startDt.add(const Duration(hours: 4));
    final deadlineDt = startDt.subtract(const Duration(days: 1));

    _titleCtrl = TextEditingController(text: (e?['title'] as String?) ?? '');
    _descCtrl =
        TextEditingController(text: (e?['description'] as String?) ?? '');
    _venueCtrl = TextEditingController(text: (e?['location'] as String?) ?? '');
    _startCtrl = TextEditingController(
      text: (e?['start_datetime'] as String?) ?? _formatSqlDateTime(startDt),
    );
    _endCtrl = TextEditingController(
      text: (e?['end_datetime'] as String?) ?? _formatSqlDateTime(endDt),
    );
    _capacityCtrl = TextEditingController(
      text: (e?['capacity']?.toString()) ?? '50',
    );
    _deadlineCtrl = TextEditingController(
      text: (e?['reg_deadline'] as String?) ?? _formatSqlDateTime(deadlineDt),
    );
    _categoryId = (e?['category_id'] as String?) ??
        (widget.controller.categories.isNotEmpty
            ? widget.controller.categories.first['category_id'] as String
            : '');
    _mode = (e?['event_mode'] as String?) ?? 'Physical';
    _fikOnly = ((e?['eligibility_criteria'] as String?) ?? '')
        .toLowerCase()
        .contains('fik');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _venueCtrl.dispose();
    _startCtrl.dispose();
    _endCtrl.dispose();
    _capacityCtrl.dispose();
    _deadlineCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime(TextEditingController ctrl) async {
    final initial = DateTime.tryParse(ctrl.text.replaceFirst(' ', 'T')) ??
        DateTime.now().add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    final combined = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() => ctrl.text = _formatSqlDateTime(combined));
  }

  Future<void> _submit({required String targetStatus}) async {
    final messenger = ScaffoldMessenger.of(context);
    if (_titleCtrl.text.trim().isEmpty ||
        _descCtrl.text.trim().isEmpty ||
        _startCtrl.text.trim().isEmpty ||
        _endCtrl.text.trim().isEmpty ||
        _deadlineCtrl.text.trim().isEmpty ||
        _categoryId.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Please fill in all required fields.'),
          backgroundColor: UniScoutColors.danger,
        ),
      );
      return;
    }
    if (_venueCtrl.text.trim().isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Please enter the event venue or online meeting link.'),
          backgroundColor: UniScoutColors.danger,
        ),
      );
      return;
    }
    final cap = int.tryParse(_capacityCtrl.text.trim()) ?? 0;
    if (cap <= 0) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Capacity quota must be a positive number.'),
          backgroundColor: UniScoutColors.danger,
        ),
      );
      return;
    }

    final startDt = DateTime.tryParse(_startCtrl.text.replaceFirst(' ', 'T'));
    final endDt = DateTime.tryParse(_endCtrl.text.replaceFirst(' ', 'T'));
    final deadDt = DateTime.tryParse(_deadlineCtrl.text.replaceFirst(' ', 'T'));
    if (startDt == null || endDt == null || deadDt == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Use YYYY-MM-DD HH:MM:SS format for date & time fields.'),
          backgroundColor: UniScoutColors.danger,
        ),
      );
      return;
    }
    if (endDt.isBefore(startDt)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('End date/time must be after start date/time.'),
          backgroundColor: UniScoutColors.danger,
        ),
      );
      return;
    }
    if (deadDt.isAfter(startDt)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Registration deadline must be before event start.'),
          backgroundColor: UniScoutColors.danger,
        ),
      );
      return;
    }

    final eligibility = _fikOnly
        ? 'Open to FIK Students Only'
        : 'Open to all UniSZA students';

    final ok = await runCrudAction(
      context,
      () => _isEdit
          ? widget.controller.updateEvent(
              eventId: widget.existing!['event_id'] as String,
              categoryId: _categoryId,
              title: _titleCtrl.text.trim(),
              description: _descCtrl.text.trim(),
              eventMode: _mode,
              location: _venueCtrl.text.trim(),
              startDatetime: _startCtrl.text.trim(),
              endDatetime: _endCtrl.text.trim(),
              regDeadline: _deadlineCtrl.text.trim(),
              capacity: cap,
              eligibilityCriteria: eligibility,
              eventStatus: targetStatus,
            )
          : widget.controller.createEvent(
              organizerId: widget.controller.currentOrganizerId,
              categoryId: _categoryId,
              title: _titleCtrl.text.trim(),
              description: _descCtrl.text.trim(),
              eventMode: _mode,
              location: _venueCtrl.text.trim(),
              startDatetime: _startCtrl.text.trim(),
              endDatetime: _endCtrl.text.trim(),
              regDeadline: _deadlineCtrl.text.trim(),
              capacity: cap,
              eligibilityCriteria: eligibility,
              eventStatus: targetStatus,
            ),
      fallbackMessage: targetStatus == 'D'
          ? 'Event saved as draft'
          : _isEdit
              ? 'Changes submitted for review'
              : 'Event submitted for approval',
    );
    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isEdit ? 'Edit Campus Event' : 'Create Campus Event',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            Text(
              _isEdit
                  ? 'Changes will be reviewed by administration'
                  : 'Fill in event details below',
              style: TextStyle(
                fontSize: 12,
                color: _isEdit ? UniScoutColors.primary : UniScoutColors.muted,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(
              labelText: 'Event Title *',
              hintText: 'e.g. UniSZA Flutter Mobile Workshop',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'About this event *',
              hintText: 'Describe objectives, agenda, and speaker details...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          if (widget.controller.categories.isNotEmpty)
            LabeledDropdown<String>(
              label: 'Category',
              value: _categoryId,
              items: widget.controller.categories
                  .map(
                    (c) => DropdownMenuItem<String>(
                      value: c['category_id'] as String,
                      child: Text(c['category_name'] as String),
                    ),
                  )
                  .toList(),
              onChanged: (v) =>
                  setState(() => _categoryId = v ?? _categoryId),
            ),
          const SizedBox(height: 14),
          const Text(
            'Mode',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Row(
            children: ['Physical', 'Online', 'Hybrid'].map((m) {
              final selected = _mode == m;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Center(child: Text(m)),
                    selected: selected,
                    onSelected: (_) => setState(() => _mode = m),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _venueCtrl,
            decoration: InputDecoration(
              labelText: _mode == 'Online'
                  ? 'Meeting Link / Platform *'
                  : 'Venue / Location *',
              hintText: _mode == 'Online'
                  ? 'e.g. Google Meet / Zoom'
                  : 'e.g. Software Lab 3, Block D, UniSZA Besut Campus',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _startCtrl,
                  readOnly: true,
                  onTap: () => _pickDateTime(_startCtrl),
                  decoration: const InputDecoration(
                    labelText: 'Start Date & Time *',
                    suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _endCtrl,
                  readOnly: true,
                  onTap: () => _pickDateTime(_endCtrl),
                  decoration: const InputDecoration(
                    labelText: 'End Date & Time *',
                    suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _capacityCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Capacity Quota *',
                    hintText: 'e.g. 50',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _deadlineCtrl,
                  readOnly: true,
                  onTap: () => _pickDateTime(_deadlineCtrl),
                  decoration: const InputDecoration(
                    labelText: 'Registration Deadline *',
                    suffixIcon: Icon(Icons.event_busy_outlined, size: 18),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SwitchListTile(
            title: const Text(
              'Open to FIK Students Only',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            subtitle: const Text(
              'Limit eligibility to Faculty of Informatics & Computing',
              style: TextStyle(fontSize: 12),
            ),
            value: _fikOnly,
            onChanged: (v) => setState(() => _fikOnly = v),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: UniScoutColors.border),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => _submit(targetStatus: 'P'),
            style: FilledButton.styleFrom(
              backgroundColor: UniScoutColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              _isEdit ? 'SUBMIT CHANGES FOR REVIEW' : 'SUBMIT FOR APPROVAL',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => _submit(targetStatus: 'D'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('SAVE AS DRAFT'),
          ),
        ],
      ),
    );
  }
}

/// Cancel event screen with required reason & participant notification acknowledgement.
class CancelEventScreen extends StatefulWidget {
  const CancelEventScreen({
    super.key,
    required this.controller,
    required this.event,
  });

  final UniScoutController controller;
  final Map<String, dynamic> event;

  @override
  State<CancelEventScreen> createState() => _CancelEventScreenState();
}

class _CancelEventScreenState extends State<CancelEventScreen> {
  final _reasonCtrl = TextEditingController();
  bool _acknowledged = false;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmCancel() async {
    final messenger = ScaffoldMessenger.of(context);
    if (_reasonCtrl.text.trim().isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Please enter a reason for cancellation.'),
          backgroundColor: UniScoutColors.danger,
        ),
      );
      return;
    }
    if (!_acknowledged) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Please confirm you understand this affects all registered participants.',
          ),
          backgroundColor: UniScoutColors.danger,
        ),
      );
      return;
    }
    final ok = await runCrudAction(
      context,
      () => widget.controller.cancelEvent(
        eventId: widget.event['event_id'] as String,
        reason: _reasonCtrl.text.trim(),
      ),
    );
    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    return Scaffold(
      appBar: AppBar(title: const Text('Cancel Event')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: UniScoutColors.danger.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'This will cancel the event for everyone.',
                  style: TextStyle(
                    color: UniScoutColors.danger,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'All active registrations will be cancelled and affected participants will receive a cancellation notification.',
                  style: TextStyle(color: UniScoutColors.danger, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: UniScoutColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e['title'] as String,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${e['start_datetime']}\n${e['location']}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: UniScoutColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Reason for cancellation *',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _reasonCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Explain why this event must be cancelled...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          CheckboxListTile(
            value: _acknowledged,
            onChanged: (v) => setState(() => _acknowledged = v ?? false),
            title: const Text(
              'I understand this invalidates admission passes and notifies all registered participants.',
              style: TextStyle(fontSize: 13, color: UniScoutColors.danger),
            ),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _confirmCancel,
            style: FilledButton.styleFrom(
              backgroundColor: UniScoutColors.danger,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text(
              'CONFIRM EVENT CANCELLATION',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Keep Event'),
          ),
        ],
      ),
    );
  }
}

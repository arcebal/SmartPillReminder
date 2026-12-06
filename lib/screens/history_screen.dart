import 'package:flutter/material.dart';
import '../controller/pillbox_controller.dart';
import '../models/pillbox_models.dart';
import '../theme/pillbox_theme.dart';
import '../utils/time_format.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.controller});
  final PillboxController controller;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int? _filter;
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final rows = c.history
        .where((e) =>
            !e.test &&
            (_filter == null ||
                (_filter == 0 ? e.slot == 0 : e.slot == _filter)))
        .toList()
      ..sort((a, b) => b.dateTime!.compareTo(a.dateTime!));
    final groups = <String, List<LogEntry>>{};
    for (final e in rows) {
      final d = e.dateTime!;
      (groups[_groupName(d)] ??= []).add(e);
    }
    return Scaffold(
        appBar: AppBar(title: const Text('History'), actions: [
          IconButton(
              tooltip: 'Clear history',
              onPressed: c.history.isEmpty ? null : _clear,
              icon: const Icon(Icons.delete_outline))
        ]),
        body: RefreshIndicator(
            onRefresh: () async {
              await c.syncHistory();
              if (mounted) setState(() {});
            },
            child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Wrap(spacing: 8, children: [
                    for (final f in [null, 1, 2, 3, 0])
                      ChoiceChip(
                          label: Text(f == null
                              ? 'All'
                              : f == 0
                                  ? 'Lid'
                                  : '$f'),
                          selected: _filter == f,
                          selectedColor: PillBoxColors.goldTint,
                          backgroundColor: PillBoxColors.raised,
                          labelStyle: TextStyle(
                              color: _filter == f
                                  ? PillBoxColors.navy
                                  : PillBoxColors.silver,
                              fontWeight: FontWeight.w600),
                          onSelected: (_) => setState(() => _filter = f))
                  ]),
                  if (c.historyRepository.syncError != null)
                    const Card(
                        child: ListTile(
                            leading: Icon(Icons.cloud_off_outlined),
                            title: Text('Cloud history is unavailable'),
                            subtitle: Text(
                                'History saved on this phone is still available.'))),
                  const SizedBox(height: 12),
                  if (rows.isEmpty)
                    Card(
                        child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Center(
                                child: Text(c.connected
                                    ? 'No history yet. Events will appear here.'
                                    : 'Saved events will appear here when available.')))),
                  for (final entry in groups.entries) ...[
                    Padding(
                        padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                        child: Text(entry.key,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: PillBoxColors.silver))),
                    for (final e in entry.value)
                      Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                              leading: CircleAvatar(
                                  backgroundColor: PillBoxColors.raised,
                                  foregroundColor: _eventColor(e.event),
                                  child: Icon(_eventIcon(e.event))),
                              title: Text(_eventLabel(e.event)),
                              subtitle: Text(e.slot == 0
                                  ? 'Lid'
                                  : (e.label.isEmpty
                                      ? 'Compartment ${e.slot}'
                                      : e.label)),
                              trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [Text(formatEventTime(e.time))]))),
                  ],
                ])));
  }

  String _groupName(DateTime d) {
    final n = DateTime.now(),
        today = DateTime(n.year, n.month, n.day),
        date = DateTime(d.year, d.month, d.day);
    if (date == today) return 'Today';
    if (date == today.subtract(const Duration(days: 1))) return 'Yesterday';
    const m = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${m[d.month - 1]} ${d.day}, ${d.year}';
  }

  String _eventLabel(String e) => switch (e) {
        'alert' => 'Reminder',
        'repeat' => 'Reminder repeated',
        'door_opened' => 'Lid opened',
        'taken' => 'Taken',
        'missed' => 'Missed',
        'opened' => 'Lid opened (no alarm)',
        _ => 'Event'
      };
  IconData _eventIcon(String e) => switch (e) {
        'alert' || 'repeat' => Icons.notifications_active_outlined,
        'door_opened' || 'opened' => Icons.door_front_door_outlined,
        'taken' => Icons.check_circle_outline,
        'missed' => Icons.warning_amber_rounded,
        _ => Icons.event_note_outlined
      };
  Color _eventColor(String e) => switch (e) {
        'taken' => PillBoxColors.stateForeground('taken'),
        'missed' => PillBoxColors.stateForeground('missed'),
        'alert' || 'repeat' => PillBoxColors.stateForeground('alert'),
        'door_opened' || 'opened' => PillBoxColors.stateForeground('opened'),
        _ => PillBoxColors.silver
      };
  Future<void> _clear() async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
                title: const Text('Clear saved history?'),
                content: const Text(
                    'This removes the history stored in your account and on this phone.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Clear'))
                ]));
    if (yes == true) await widget.controller.clearHistory();
  }
}

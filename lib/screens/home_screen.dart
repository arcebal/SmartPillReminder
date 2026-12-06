import 'package:flutter/material.dart';
import '../controller/pillbox_controller.dart';
import '../models/pillbox_models.dart';
import '../theme/pillbox_theme.dart';
import '../utils/time_format.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});
  final PillboxController controller;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _labels = List.generate(3, (_) => TextEditingController());
  final _dirty = List.filled(3, false);
  final _times = <int, TimeOfDay>{};
  final _expanded = <int, bool>{};
  List<SlotInfo> _oldSlots = [];
  @override
  void initState() {
    super.initState();
    for (var i = 0; i < 3; i++) {
      _labels[i].addListener(() => _dirty[i] = true);
    }
    widget.controller.addListener(_sync);
    _sync();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_sync);
    for (final c in _labels) {
      c.dispose();
    }
    super.dispose();
  }

  void _sync() {
    final slots = widget.controller.status?.slots;
    if (slots == null) return;
    for (var i = 0; i < 3 && i < slots.length; i++) {
      final s = slots[i], old = i < _oldSlots.length ? _oldSlots[i] : null;
      if (!_dirty[i] ||
          (old != null &&
              (old.label != s.label ||
                  old.hour != s.hour ||
                  old.minute != s.minute))) {
        _labels[i].text = s.label;
        _dirty[i] = false;
      }
    }
    _oldSlots = List.of(slots);
  }

  Color _color(String state) => PillBoxColors.stateBackground(state);
  IconData _statusIcon(String state) => switch (state) {
        'alert' => Icons.notifications_active_outlined,
        'opened' => Icons.door_front_door_outlined,
        'taken' => Icons.check_circle_outline,
        'missed' => Icons.error_outline,
        _ => Icons.alarm_outlined,
      };
  String _statusLabel(SlotInfo s) => switch (s.state) {
        'alert' => 'Reminder due',
        'opened' => 'Waiting for confirmation',
        'taken' => 'Taken',
        'missed' => 'Missed',
        _ => s.enabled ? 'Reminder on' : 'Reminder off',
      };
  String _message(SlotInfo? s) => switch (s?.state) {
        'alert' => 'Time to take ${s!.label}. Open the lid.',
        'opened' => 'Lid opened. Press I took it after taking ${s!.label}.',
        'taken' => '${s!.label} taken',
        'missed' => '${s!.label} missed',
        _ => 'Waiting for the next dose'
      };
  Future<void> _pick(SlotInfo s) async {
    final value = await showTimePicker(
        context: context,
        initialTime:
            _times[s.slot] ?? TimeOfDay(hour: s.hour, minute: s.minute),
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
            child: child!));
    if (value != null && mounted) setState(() => _times[s.slot] = value);
  }

  Future<void> _save(SlotInfo s) async {
    final i = s.slot - 1;
    final label = _labels[i].text.trim();
    final valid = RegExp(r'^[A-Za-z0-9 _.,:()#/-]{0,12}$').hasMatch(label);
    if (!valid) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Use up to 12 letters, numbers, spaces, or - _ . , : ( ) # /')));
      return;
    }
    final time = _times[s.slot] ?? TimeOfDay(hour: s.hour, minute: s.minute);
    final title = label.isEmpty ? 'Dose ${s.slot}' : label;
    final saved = await widget.controller.run(() => widget.controller.api
        .schedule(
            slot: s.slot,
            hour: time.hour,
            minute: time.minute,
            on: s.enabled,
            label: title));
    if (!saved) return;
    final confirmed = widget.controller.status?.slots
        .where((slot) => slot.slot == s.slot)
        .firstOrNull;
    if (confirmed == null ||
        confirmed.hour != time.hour ||
        confirmed.minute != time.minute ||
        confirmed.enabled != s.enabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'The pill box did not confirm the new reminder time. Your selection is still here; check the connection and try again.')));
      }
      return;
    }
    if (mounted)
      setState(() {
        _labels[i].text = title;
        _dirty[i] = false;
        _times.remove(s.slot);
      });
  }

  Future<void> _switch(SlotInfo s, bool on) async {
    await widget.controller.run(() => widget.controller.api.schedule(
        slot: s.slot, hour: s.hour, minute: s.minute, on: on, label: s.label));
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller, status = c.status;
    final connectedState = c.connected ? 'taken' : 'missed';
    final lidState = status?.lid == 'open' ? 'opened' : 'idle';
    final alarms = status?.slots
            .where((s) => s.state == 'alert' || s.state == 'opened')
            .toList() ??
        [];
    return Scaffold(
        appBar: AppBar(
            toolbarHeight: 64,
            title: Row(mainAxisSize: MainAxisSize.min, children: [
              Image.asset('images/brand_logo.jpg',
                  width: 48, height: 48, semanticLabel: "Pill o'Clock logo"),
              const SizedBox(width: 10),
              const Text("Pill o'Clock",
                  style: TextStyle(fontWeight: FontWeight.bold))
            ])),
        body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Row(children: [
                Expanded(
                    child: Card(
                        color: _color(connectedState),
                        child: ListTile(
                            dense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 12),
                            leading: Icon(
                                c.connected ? Icons.wifi : Icons.wifi_off,
                                color: PillBoxColors.stateForeground(
                                    connectedState)),
                            title: Text(c.connected ? 'Connected' : 'Offline',
                                style: TextStyle(
                                    color: PillBoxColors.stateForeground(
                                        connectedState),
                                    fontWeight: FontWeight.w600))))),
                const SizedBox(width: 10),
                Expanded(
                    child: Card(
                        color: _color(lidState),
                        child: ListTile(
                            dense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 12),
                            leading: Icon(
                                status?.lid == 'open'
                                    ? Icons.meeting_room_outlined
                                    : Icons.door_front_door_outlined,
                                color: PillBoxColors.stateForeground(lidState)),
                            title: Text('Lid ${status?.lid ?? '—'}',
                                style: TextStyle(
                                    color:
                                        PillBoxColors.stateForeground(lidState),
                                    fontWeight: FontWeight.w600))))),
              ]),
              Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                          formatClock(status?.time ?? '') == ''
                              ? 'Box clock unavailable'
                              : 'Box time · ${formatClock(status!.time)}',
                          style: const TextStyle(color: PillBoxColors.muted)))),
              if (alarms.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                    color: _color(alarms.first.state),
                    child: ListTile(
                        leading: Icon(Icons.notifications_active_outlined,
                            color: PillBoxColors.stateForeground(
                                alarms.first.state)),
                        title: Text(alarms.length == 1
                            ? 'Dose needs attention'
                            : '${alarms.length} doses need attention'),
                        subtitle: const Text(
                            'Confirm each dose on its compartment card below.'))),
              ],
              const SizedBox(height: 14),
              Text('Your compartments',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              for (var i = 0; i < 3; i++)
                if (i < (status?.slots.length ?? 0)) _card(status!.slots[i], c),
              if (status == null)
                Card(
                    child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Center(
                            child: Text(c.ip.isEmpty
                                ? 'Add your pill box address in Settings.'
                                : 'Connecting to your pill box…')))),
              if (status != null && !status.timeOk)
                const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('Syncing the pill box clock with your phone…',
                        textAlign: TextAlign.center)),
            ]));
  }

  Widget _card(SlotInfo s, PillboxController c) {
    final i = s.slot - 1;
    final time = _times[s.slot];
    final active = s.state == 'alert' || s.state == 'opened';
    final expanded = _expanded[s.slot] ?? false;
    return Card(
        margin: const EdgeInsets.only(bottom: 12),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 16),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            onExpansionChanged: (value) =>
                setState(() => _expanded[s.slot] = value),
            title: Text(s.label.isEmpty ? 'Dose ${s.slot}' : s.label,
                maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Row(children: [
              Icon(_statusIcon(s.state),
                  size: 16, color: PillBoxColors.stateForeground(s.state)),
              const SizedBox(width: 6),
              Text(_statusLabel(s),
                  style: TextStyle(
                      color: PillBoxColors.stateForeground(s.state),
                      fontWeight: FontWeight.w600))
            ]),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (active)
                FilledButton.tonal(
                    onPressed: c.busy
                        ? null
                        : () => c.run(() => c.api.ack(slot: s.slot)),
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 10)),
                    child: const Text('I took it')),
              Icon(expanded ? Icons.expand_less : Icons.expand_more),
            ]),
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SizedBox(height: 12),
                TextField(
                    controller: _labels[i],
                    maxLength: 12,
                    decoration: InputDecoration(
                        labelText: 'Compartment ${s.slot} title',
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                        counterText: '',
                        isDense: true)),
                Row(children: [
                  const Icon(Icons.alarm, color: PillBoxColors.yellow),
                  const SizedBox(width: 8),
                  TextButton(
                      onPressed: () => _pick(s),
                      child: Text(
                          formatTime(
                              time?.hour ?? s.hour, time?.minute ?? s.minute),
                          style: const TextStyle(
                              color: PillBoxColors.silver,
                              fontSize: 20,
                              fontWeight: FontWeight.bold))),
                  const Spacer(),
                  const Text('Reminder'),
                  Switch(
                      value: s.enabled,
                      onChanged: c.busy ? null : (v) => _switch(s, v))
                ]),
                if (active)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(_message(s),
                          style: TextStyle(
                              color: PillBoxColors.stateForeground(s.state),
                              fontWeight: FontWeight.w600))),
                Row(children: [
                  Expanded(
                      child: FilledButton.icon(
                          onPressed: c.busy ? null : () => _save(s),
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('Save'))),
                  const SizedBox(width: 8),
                  Expanded(
                      child: OutlinedButton.icon(
                          onPressed: c.busy
                              ? null
                              : () => c.run(() => c.api.test(s.slot)),
                          icon: const Icon(Icons.notifications_active_outlined,
                              size: 18),
                          label: const Text('Test alarm')))
                ])
              ])
            ]));
  }
}

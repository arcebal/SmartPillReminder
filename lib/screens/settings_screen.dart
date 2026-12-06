import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../controller/pillbox_controller.dart';
import '../theme/pillbox_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen(
      {super.key, required this.controller, this.firstLaunch = false});
  final PillboxController controller;
  final bool firstLaunch;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _ip = TextEditingController();
  bool _busy = false, _sound = true;
  @override
  void initState() {
    super.initState();
    _ip.text = widget.controller.ip;
  }

  @override
  void dispose() {
    _ip.dispose();
    super.dispose();
  }

  String? _validIp() {
    final value = _ip.text.trim();
    final ok = RegExp(r'^(?:[0-9]{1,3}\.){3}[0-9]{1,3}$').hasMatch(value) &&
        value
            .split('.')
            .every((x) => int.tryParse(x) != null && int.parse(x) <= 255);
    return ok ? value : null;
  }

  Future<void> _save() async {
    final value = _validIp();
    if (value == null) {
      _message('Enter a valid IPv4 address.');
      return;
    }
    setState(() => _busy = true);
    await widget.controller.saveIp(value);
    if (mounted) {
      setState(() => _busy = false);
      _message(widget.controller.connected
          ? 'Pill box address saved.'
          : 'Address saved. Pill box is offline.');
    }
  }

  Future<void> _test() async {
    final value = _validIp();
    if (value == null) {
      _message('Enter a valid IPv4 address.');
      return;
    }
    setState(() => _busy = true);
    final ok = await widget.controller.testConnection(value);
    if (mounted) {
      setState(() => _busy = false);
      _message(ok
          ? 'Connected to the pill box.'
          : 'Connection failed. Check the address and Wi-Fi.');
    }
  }

  void _message(String text) {
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller, status = c.status;
    final alarmActive =
        status?.slots.any((s) => s.state == 'alert' || s.state == 'opened') ??
            false;
    return Scaffold(
        appBar: AppBar(
            title: Text(widget.firstLaunch && c.ip.isEmpty
                ? 'Connect your pill box'
                : 'Settings'),
            automaticallyImplyLeading: false),
        body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Card(
                  child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Connection',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 12),
                            TextField(
                                controller: _ip,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: const InputDecoration(
                                    labelText: 'Box address',
                                    hintText: '192.168.1.38',
                                    prefixIcon: Icon(Icons.wifi))),
                            const SizedBox(height: 8),
                            FilledButton.icon(
                                onPressed: _busy ? null : _save,
                                icon: const Icon(Icons.save_outlined),
                                label: const Text('Save')),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                                onPressed: _busy ? null : _test,
                                icon: const Icon(Icons.wifi_find),
                                label: const Text('Test connection')),
                            const SizedBox(height: 8),
                            if (c.connected && status != null)
                              Text(
                                  'Connected · ${status.mode.toUpperCase()} · ${status.ip}'),
                            const SizedBox(height: 8),
                            const Text(
                                "Use the address shown on the box screen: restart the box, or hold the lid open for 5 seconds. If the box shows 'Own network', join the WiFi PillBox (password pillbox123) and use 192.168.4.1. If it does not connect, turn off mobile data.",
                                style: TextStyle(
                                    color: PillBoxColors.muted, height: 1.5))
                          ]))),
              const SizedBox(height: 18),
              Text('Exhibit mode',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Card(
                  child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                                'Play a 20-second light and sound demo.'),
                            const SizedBox(height: 12),
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              for (final x in [
                                (1, 'Christmas'),
                                (2, 'Phonk'),
                                (3, 'Budots')
                              ])
                                OutlinedButton(
                                    onPressed: _busy ||
                                            alarmActive ||
                                            !c.connected
                                        ? null
                                        : () => c.run(() => c.api
                                            .demo(theme: x.$1, sound: _sound)),
                                    child: Text(x.$2)),
                              OutlinedButton(
                                  onPressed: _busy ||
                                          alarmActive ||
                                          !c.connected
                                      ? null
                                      : () => c.run(() =>
                                          c.api.demo(theme: 0, sound: _sound)),
                                  child: const Text('Stop'))
                            ]),
                            SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Play sound'),
                                value: _sound,
                                onChanged: (v) => setState(() => _sound = v)),
                            if (alarmActive)
                              Text('A real alarm is active.',
                                  style: TextStyle(
                                      color: PillBoxColors.stateForeground(
                                          'alert'))),
                            if ((status?.demo ?? 0) > 0)
                              Text(
                                  'Demo is running: ${[
                                    '',
                                    'Christmas',
                                    'Phonk',
                                    'Budots'
                                  ][status!.demo.clamp(0, 3)]}',
                                  style: const TextStyle(
                                      color: PillBoxColors.yellow)),
                            if (!c.connected)
                              const Text(
                                  'Connect to the pill box to use exhibit mode.',
                                  style: TextStyle(color: PillBoxColors.muted))
                          ]))),
              const SizedBox(height: 18),
              Card(
                  child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Account',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            Text(
                                Supabase.instance.client.auth.currentUser
                                        ?.email ??
                                    'Signed in',
                                style: const TextStyle(
                                    color: PillBoxColors.muted)),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                                onPressed: () async =>
                                    Supabase.instance.client.auth.signOut(),
                                icon: const Icon(Icons.logout),
                                label: const Text('Sign out'))
                          ]))),
            ]));
  }
}

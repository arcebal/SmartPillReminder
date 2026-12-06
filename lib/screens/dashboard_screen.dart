import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../controller/pillbox_controller.dart';
import '../logic/analytics.dart';
import '../models/pillbox_models.dart';
import '../theme/pillbox_theme.dart';
import '../utils/time_format.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.controller});
  final PillboxController controller;
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _days = 7;
  @override
  Widget build(BuildContext context) {
    final c = widget.controller,
        now = DateTime.now(),
        records = buildDoseRecords(c.history, now: now);
    final range = outcomesInRange(records, now, _days),
        taken = range.where((r) => r.outcome == 'taken').length,
        missed = range.where((r) => r.outcome == 'missed').length;
    final today = DateTime(now.year, now.month, now.day);
    return Scaffold(
        appBar: AppBar(title: const Text('Dashboard')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          _heading('Today'),
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(children: [
                    if (c.status?.slots.where((s) => s.enabled).isEmpty ?? true)
                      const Text('No active reminders'),
                    for (final s in c.status?.slots.where((s) => s.enabled) ??
                        <SlotInfo>[])
                      _todayRow(s, records, now),
                    if ((c.status?.slots.where((s) => s.enabled).isNotEmpty ??
                        false))
                      Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(_nextDose(c.status!.slots, now)))),
                  ]))),
          const SizedBox(height: 14),
          _heading('Adherence'),
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(children: [
                    SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 7, label: Text('7 days')),
                          ButtonSegment(value: 30, label: Text('30 days'))
                        ],
                        selected: {
                          _days
                        },
                        onSelectionChanged: (s) =>
                            setState(() => _days = s.first)),
                    const SizedBox(height: 16),
                    if (taken + missed == 0)
                      const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('No data yet'))
                    else
                      SizedBox(
                          height: 190,
                          child: Stack(alignment: Alignment.center, children: [
                            PieChart(PieChartData(
                                centerSpaceRadius: 50,
                                sectionsSpace: 2,
                                sections: [
                                  if (taken > 0)
                                    PieChartSectionData(
                                        value: taken.toDouble(),
                                        color:
                                            PillBoxColors.stateAccent('taken'),
                                        showTitle: false),
                                  if (missed > 0)
                                    PieChartSectionData(
                                        value: missed.toDouble(),
                                        color:
                                            PillBoxColors.stateAccent('missed'),
                                        showTitle: false)
                                ])),
                            Text('${adherencePercent(range)}%',
                                style: const TextStyle(
                                    fontSize: 24, fontWeight: FontWeight.bold))
                          ])),
                    if (taken + missed > 0) ...[
                      const SizedBox(height: 8),
                      Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 20,
                          children: [
                            _legend(PillBoxColors.stateAccent('taken'),
                                '$taken taken'),
                            _legend(PillBoxColors.stateAccent('missed'),
                                '$missed missed'),
                          ])
                    ],
                  ]))),
          const SizedBox(height: 14),
          _heading('Last 7 days'),
          Card(
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 18, 16, 12),
                  child: SizedBox(
                      height: 190, child: _weeklyChart(records, today)))),
          const SizedBox(height: 14),
          _heading('Your streak'),
          Card(
              child: ListTile(
                  leading: const Icon(Icons.local_fire_department,
                      color: PillBoxColors.yellow, size: 32),
                  title: Text('${streakDays(records, now)} day streak'),
                  subtitle:
                      const Text('Days with outcomes and no missed doses'))),
          const SizedBox(height: 14),
          _heading('Response time'),
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(children: [
                    for (var i = 1; i <= 3; i++) _responseRow(i, records)
                  ]))),
          const SizedBox(height: 14),
          _heading('Lid activity'),
          Card(
              child: ListTile(
                  leading: const Icon(Icons.door_front_door_outlined,
                      color: PillBoxColors.yellow),
                  title: Text(
                      '${unscheduledOpenings(c.history, now)} unscheduled openings'),
                  subtitle: const Text('In the last 7 days'))),
          const SizedBox(height: 18),
          const Text('Based on events saved on this phone.',
              textAlign: TextAlign.center,
              style: TextStyle(color: PillBoxColors.muted)),
        ]));
  }

  Widget _heading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)));

  Widget _legend(Color color, String label) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 6),
        Text(label)
      ]);

  Widget _todayRow(SlotInfo s, List<DoseRecord> records, DateTime now) {
    final r = records
        .where((r) =>
            r.slot == s.slot &&
            r.alert.year == now.year &&
            r.alert.month == now.month &&
            r.alert.day == now.day)
        .lastOrNull;
    final minutes = (s.hour * 60 + s.minute) - (now.hour * 60 + now.minute);
    final status = r?.outcome == 'taken'
        ? 'Taken'
        : r?.outcome == 'missed'
            ? 'Missed'
            : r != null && r.outcome == null
                ? 'Pending'
                : minutes <= 0
                    ? 'Due now'
                    : 'Upcoming';
    return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
            backgroundColor: PillBoxColors.raised, child: Text('${s.slot}')),
        title: Text(s.label),
        subtitle: Text(formatTime(s.hour, s.minute)),
        trailing: Text(status,
            style: TextStyle(
                color: status == 'Missed'
                    ? PillBoxColors.stateForeground('missed')
                    : status == 'Taken'
                        ? PillBoxColors.stateForeground('taken')
                        : null)));
  }

  String _nextDose(List<SlotInfo> slots, DateTime now) {
    final entries = slots
        .where((s) => s.enabled)
        .map((s) =>
            (s, DateTime(now.year, now.month, now.day, s.hour, s.minute)))
        .where((e) => e.$2.isAfter(now))
        .toList()
      ..sort((a, b) => a.$2.compareTo(b.$2));
    if (entries.isEmpty) return 'No more doses scheduled today';
    final d = entries.first.$2.difference(now);
    return 'Next dose in ${d.inHours}h ${d.inMinutes.remainder(60)}m';
  }

  Widget _weeklyChart(List<DoseRecord> records, DateTime today) =>
      BarChart(BarChartData(
          maxY: 5,
          barGroups: [for (var i = 6; i >= 0; i--) _bar(i, records, today)],
          titlesData: FlTitlesData(
              leftTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles:
                  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (x, meta) {
                        final d = today.subtract(Duration(days: 6 - x.toInt()));
                        return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                                [
                                  'M',
                                  'T',
                                  'W',
                                  'T',
                                  'F',
                                  'S',
                                  'S'
                                ][d.weekday - 1],
                                style: const TextStyle(fontSize: 11)));
                      }))),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false)));
  BarChartGroupData _bar(int i, List<DoseRecord> records, DateTime today) {
    final day = today.subtract(Duration(days: 6 - i));
    final values = records.where((r) =>
        r.alert.year == day.year &&
        r.alert.month == day.month &&
        r.alert.day == day.day);
    final ok = values.where((r) => r.outcome == 'taken').length.toDouble(),
        bad = values.where((r) => r.outcome == 'missed').length.toDouble();
    return BarChartGroupData(x: i, barRods: [
      BarChartRodData(
          toY: ok + bad,
          rodStackItems: [
            if (ok > 0)
              BarChartRodStackItem(0, ok, PillBoxColors.stateAccent('taken')),
            if (bad > 0)
              BarChartRodStackItem(
                  ok, ok + bad, PillBoxColors.stateAccent('missed'))
          ],
          width: 16,
          borderRadius: BorderRadius.circular(5))
    ]);
  }

  Widget _responseRow(int slot, List<DoseRecord> records) {
    final rows = records.where((r) => r.slot == slot).toList();
    String avg(Iterable<int> diffs) {
      final values = diffs.toList();
      return values.isEmpty
          ? '—'
          : '${(values.reduce((a, b) => a + b) / values.length).round()} min';
    }

    return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(widget.controller.status?.slots
                .where((s) => s.slot == slot)
                .firstOrNull
                ?.label ??
            rows.firstOrNull?.label ??
            'Compartment $slot'),
        subtitle: Text(
            'To lid open: ${avg(rows.where((r) => r.opened != null).map((r) => r.opened!.difference(r.alert).inMinutes))} · To confirmation: ${avg(rows.where((r) => r.confirmed != null).map((r) => r.confirmed!.difference(r.alert).inMinutes))}'));
  }
}

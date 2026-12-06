import '../models/pillbox_models.dart';

class DoseRecord {
  const DoseRecord(
      {required this.slot,
      required this.label,
      required this.alert,
      this.opened,
      this.confirmed,
      this.outcome});
  final int slot;
  final String label;
  final DateTime alert;
  final DateTime? opened;
  final DateTime? confirmed;
  final String? outcome;
}

List<DoseRecord> buildDoseRecords(List<LogEntry> entries, {DateTime? now}) {
  final sorted = entries
      .where((e) =>
          !e.test && e.slot > 0 && e.dateTime != null && e.event != 'repeat')
      .toList()
    ..sort((a, b) => a.dateTime!.compareTo(b.dateTime!));
  final result = <DoseRecord>[];
  for (final alert in sorted.where((e) => e.event == 'alert')) {
    final time = alert.dateTime!;
    final next = sorted
        .where((e) =>
            e.slot == alert.slot &&
            e.event == 'alert' &&
            e.dateTime!.isAfter(time))
        .firstOrNull
        ?.dateTime;
    final events = sorted
        .where((e) =>
            e.slot == alert.slot &&
            e.dateTime!.isAfter(time) &&
            (next == null || e.dateTime!.isBefore(next)))
        .toList();
    final outcome = events
        .where((e) => e.event == 'taken' || e.event == 'missed')
        .firstOrNull;
    final opened = events.where((e) => e.event == 'door_opened').firstOrNull;
    result.add(DoseRecord(
        slot: alert.slot,
        label: alert.label,
        alert: time,
        opened: opened?.dateTime,
        confirmed: outcome?.event == 'taken' ? outcome?.dateTime : null,
        outcome: outcome?.event));
  }
  final at = now ?? DateTime.now();
  return result
      .where((r) =>
          r.outcome != null ||
          (!r.alert.isAfter(at) && at.difference(r.alert).inMinutes < 45))
      .toList();
}

List<DoseRecord> outcomesInRange(
        List<DoseRecord> records, DateTime now, int days) =>
    records
        .where((r) =>
            r.outcome != null &&
            !r.alert.isBefore(DateTime(now.year, now.month, now.day)
                .subtract(Duration(days: days - 1))))
        .toList();
int adherencePercent(List<DoseRecord> records) {
  final done = records
      .where((r) => r.outcome == 'taken' || r.outcome == 'missed')
      .toList();
  return done.isEmpty
      ? 0
      : (100 * done.where((r) => r.outcome == 'taken').length / done.length)
          .round();
}

int streakDays(List<DoseRecord> records, DateTime now) {
  final dates = <DateTime, List<DoseRecord>>{};
  for (final r in records.where((r) => r.outcome != null)) {
    final d = DateTime(r.alert.year, r.alert.month, r.alert.day);
    (dates[d] ??= []).add(r);
  }
  var day = DateTime(now.year, now.month, now.day);
  if (!dates.containsKey(day)) day = day.subtract(const Duration(days: 1));
  var count = 0;
  while (dates[day]?.isNotEmpty == true &&
      dates[day]!.every((r) => r.outcome != 'missed')) {
    count++;
    day = day.subtract(const Duration(days: 1));
  }
  return count;
}

int unscheduledOpenings(List<LogEntry> entries, DateTime now) => entries
    .where((e) =>
        e.event == 'opened' &&
        !e.test &&
        e.dateTime != null &&
        !e.dateTime!.isBefore(now.subtract(const Duration(days: 7))) &&
        !e.dateTime!.isAfter(now))
    .length;

class PillboxStatus {
  const PillboxStatus(
      {required this.timeOk,
      required this.time,
      required this.ip,
      required this.mode,
      required this.lid,
      required this.demo,
      required this.slots});
  final bool timeOk;
  final String time;
  final String ip;
  final String mode;
  final String lid;
  final int demo;
  final List<SlotInfo> slots;

  factory PillboxStatus.fromJson(Map<String, dynamic> json) => PillboxStatus(
        timeOk: json['time_ok'] == true,
        time: json['time'] as String? ?? '',
        ip: json['ip'] as String? ?? '',
        mode: json['mode'] as String? ?? '',
        lid: json['lid'] as String? ?? 'closed',
        demo: (json['demo'] as num?)?.toInt() ?? 0,
        slots: ((json['slots'] as List?) ?? const [])
            .map((e) => SlotInfo.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

class SlotInfo {
  const SlotInfo(
      {required this.slot,
      required this.label,
      required this.enabled,
      required this.hour,
      required this.minute,
      required this.state});
  final int slot;
  final String label;
  final bool enabled;
  final int hour;
  final int minute;
  final String state;
  factory SlotInfo.fromJson(Map<String, dynamic> json) => SlotInfo(
      slot: (json['slot'] as num?)?.toInt() ?? 1,
      label: json['label'] as String? ?? '',
      enabled: json['enabled'] == true,
      hour: (json['hour'] as num?)?.toInt() ?? 8,
      minute: (json['minute'] as num?)?.toInt() ?? 0,
      state: json['state'] as String? ?? 'idle');
}

class LogEntry {
  const LogEntry(
      {required this.slot,
      required this.label,
      required this.event,
      required this.test,
      required this.time});
  final int slot;
  final String label;
  final String event;
  final bool test;
  final String time;
  String get key => '$slot|$event|$time';
  DateTime? get dateTime => parseLogTime(time);
  factory LogEntry.fromJson(Map<String, dynamic> json) => LogEntry(
      slot: (json['slot'] as num?)?.toInt() ?? 0,
      label: json['label'] as String? ?? '',
      event: json['event'] as String? ?? 'opened',
      test: json['test'] == true,
      time: json['time'] as String? ?? '');
  Map<String, dynamic> toJson() => {
        'slot': slot,
        'label': label,
        'event': event,
        'test': test,
        'time': time
      };
}

DateTime? parseLogTime(String value) {
  final parsed = DateTime.tryParse(value.replaceFirst(' ', 'T'));
  return parsed == null || parsed.year < 2020 ? null : parsed;
}

String formatClock(String value) {
  final dt = DateTime.tryParse(value.replaceFirst(' ', 'T'));
  return dt == null ? value : formatTime(dt.hour, dt.minute);
}

String formatTime(int hour, int minute) {
  final h = hour % 12 == 0 ? 12 : hour % 12;
  return '$h:${minute.toString().padLeft(2, '0')} ${hour < 12 ? 'AM' : 'PM'}';
}

String formatEventTime(String value) {
  final dt = DateTime.tryParse(value.replaceFirst(' ', 'T'));
  return dt == null ? value : formatTime(dt.hour, dt.minute);
}

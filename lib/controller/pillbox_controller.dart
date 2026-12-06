import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api/esp_api.dart';
import '../data/history_repository.dart';
import '../models/pillbox_models.dart';

class PillboxController extends ChangeNotifier {
  PillboxController(this.historyRepository);
  final HistoryRepository historyRepository;
  static const _ipKey = 'esp32_ip';
  String ip = '';
  PillboxStatus? status;
  List<LogEntry> history = [];
  bool connected = false;
  bool busy = false;
  String? error;
  String? notice;
  Timer? _timer;
  DateTime? _lastLog;
  bool _timeSent = false;
  EspApi get api => EspApi(ip);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    ip = prefs.getString(_ipKey) ?? '';
    history = await historyRepository.loadAll();
    if (ip.isNotEmpty) {
      await poll();
      _timer = Timer.periodic(const Duration(seconds: 2), (_) => poll());
    }
    notifyListeners();
  }

  Future<void> saveIp(String value) async {
    ip = value.trim();
    await (await SharedPreferences.getInstance()).setString(_ipKey, ip);
    _timer?.cancel();
    status = null;
    connected = false;
    error = null;
    _timeSent = false;
    await poll();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => poll());
    notifyListeners();
  }

  Future<void> poll() async {
    if (ip.isEmpty) return;
    final wasConnected = connected;
    final previous = status;
    try {
      final next = await api.status();
      connected = true;
      error = null;
      status = next;
      if (!next.timeOk && !_timeSent) {
        _timeSent = true;
        await api.setTime(DateTime.now().millisecondsSinceEpoch ~/ 1000);
      }
      final changed = previous != null &&
          List.generate(
              3,
              (i) =>
                  previous.slots.elementAtOrNull(i)?.state !=
                  next.slots.elementAtOrNull(i)?.state).any((v) => v);
      for (var i = 0; i < 3; i++) {
        final oldState = previous?.slots.elementAtOrNull(i)?.state;
        final slot = next.slots.elementAtOrNull(i);
        if (slot != null &&
            oldState != slot.state &&
            (slot.state == 'alert' || slot.state == 'opened')) {
          HapticFeedback.heavyImpact();
          notice = slot.state == 'alert'
              ? 'Time to take ${slot.label}.'
              : '${slot.label} lid opened.';
        }
      }
      if (!wasConnected ||
          changed ||
          _lastLog == null ||
          DateTime.now().difference(_lastLog!) >= const Duration(seconds: 30))
        await syncHistory();
    } catch (e) {
      connected = false;
      error = e.toString();
      if (wasConnected || notice == null) notice = 'Pill box is offline.';
    }
    notifyListeners();
  }

  Future<void> syncHistory() async {
    if (!connected || ip.isEmpty) {
      history = await historyRepository.loadAll();
      return;
    }
    try {
      await historyRepository
          .merge((await api.log()).where((entry) => !entry.test).toList());
      history = await historyRepository.loadAll();
      _lastLog = DateTime.now();
    } catch (e) {
      error = e.toString();
      connected = false;
      notice = 'Could not refresh pill box history.';
    }
  }

  Future<bool> testConnection(String address) async {
    try {
      await EspApi(address).status();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> run(Future<PillboxStatus> Function() action) async {
    if (!connected) {
      notice = 'Connect to the pill box first.';
      notifyListeners();
      return false;
    }
    busy = true;
    notifyListeners();
    try {
      status = await action();
      error = null;
      connected = true;
      await syncHistory();
      return true;
    } catch (e) {
      error = e.toString();
      connected = false;
      notice = 'Request failed. Check the pill box connection.';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> clearHistory() async {
    try {
      await historyRepository.clear();
      history = [];
    } catch (_) {
      notice = 'Could not clear cloud history. Your saved history was kept.';
    }
    notifyListeners();
  }

  String? takeNotice() {
    final value = notice;
    notice = null;
    return value;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

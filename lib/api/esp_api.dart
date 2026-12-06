import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/pillbox_models.dart';

class EspApi {
  EspApi(String ip) : baseUrl = 'http://${ip.trim()}';
  final String baseUrl;
  static const timeout = Duration(seconds: 3);

  Future<PillboxStatus> status() async => _status(await _get('/status'));
  Future<PillboxStatus> schedule(
          {required int slot,
          required int hour,
          required int minute,
          required bool on,
          required String label}) async =>
      _status(await _get('/schedule', {
        'slot': '$slot',
        'h': '$hour',
        'm': '$minute',
        'on': on ? '1' : '0',
        'label': label
      }));
  Future<PillboxStatus> ack({int? slot}) async =>
      _status(await _get('/ack', slot == null ? null : {'slot': '$slot'}));
  Future<PillboxStatus> test(int slot) async =>
      _status(await _get('/test', {'slot': '$slot'}));
  Future<PillboxStatus> demo({required int theme, required bool sound}) async =>
      _status(
          await _get('/demo', {'theme': '$theme', if (!sound) 'sound': '0'}));
  Future<List<LogEntry>> log() async {
    final response = await http.get(_uri('/log')).timeout(timeout);
    _check(response);
    final rows = jsonDecode(response.body) as List;
    return rows
        .map((row) => LogEntry.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  Future<void> setTime(int epoch) async {
    final response =
        await http.get(_uri('/time', {'epoch': '$epoch'})).timeout(timeout);
    _check(response);
  }

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.http(Uri.parse(baseUrl).authority, path, query);
  Future<Map<String, dynamic>> _get(String path,
      [Map<String, String>? query]) async {
    final response = await http.get(_uri(path, query)).timeout(timeout);
    _check(response);
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  PillboxStatus _status(Map<String, dynamic> json) =>
      PillboxStatus.fromJson(json);
  void _check(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300)
      throw http.ClientException('ESP32 returned HTTP ${response.statusCode}');
  }
}

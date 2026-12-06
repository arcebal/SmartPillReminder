import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/pillbox_models.dart';

abstract class HistoryRepository {
  String? get syncError;
  Future<List<LogEntry>> loadAll();
  Future<void> merge(List<LogEntry> entries);
  Future<void> clear();
}

class LocalHistoryRepository implements HistoryRepository {
  LocalHistoryRepository(this.userId);

  final String userId;
  String get _key => 'pillbox_history_' + userId;
  String get _migrationKey => 'pillbox_history_migrated_' + userId;
  static const _legacyKey = 'pillbox_history';

  @override
  String? get syncError => null;

  @override
  Future<List<LogEntry>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    var raw = prefs.getString(_key);
    if (raw == null && prefs.getBool(_migrationKey) != true) {
      raw = prefs.getString(_legacyKey);
      if (raw != null) {
        await prefs.setString(_key, raw);
        await prefs.remove(_legacyKey);
      }
      await prefs.setBool(_migrationKey, true);
    }
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => LogEntry.fromJson(Map<String, dynamic>.from(e as Map)))
          .where((e) => e.dateTime != null)
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> merge(List<LogEntry> entries) async {
    final map = {for (final e in await loadAll()) e.key: e};
    for (final e in entries) {
      if (e.dateTime != null) map[e.key] = e;
    }
    final rows = map.values.toList()
      ..sort((a, b) => a.dateTime!.compareTo(b.dateTime!));
    await (await SharedPreferences.getInstance()).setString(
      _key,
      jsonEncode(rows
          .skip(rows.length > 2000 ? rows.length - 2000 : 0)
          .map((e) => e.toJson())
          .toList()),
    );
  }

  @override
  Future<void> clear() async =>
      (await SharedPreferences.getInstance()).remove(_key);
}

class SupabaseHistoryRepository implements HistoryRepository {
  SupabaseHistoryRepository(this.client, this.local);

  final SupabaseClient client;
  final LocalHistoryRepository local;
  @override
  String? syncError;

  @override
  Future<List<LogEntry>> loadAll() async {
    final user = client.auth.currentUser;
    if (user != null) {
      try {
        final rows = await client
            .from('pillbox_events')
            .select('slot,label,event,test,occurred_at')
            .eq('user_id', user.id)
            .order('occurred_at', ascending: false)
            .limit(2000)
            .timeout(const Duration(seconds: 5));
        await local.merge(rows.map(_fromCloud).toList());
        syncError = null;
      } catch (error) {
        syncError = error.toString();
      }
    }
    return local.loadAll();
  }

  @override
  Future<void> merge(List<LogEntry> entries) async {
    await local.merge(entries);
    final user = client.auth.currentUser;
    if (user == null || entries.isEmpty) return;
    try {
      await client
          .from('pillbox_events')
          .upsert(
            entries
                .where((entry) => entry.dateTime != null)
                .map((entry) => {
                      'user_id': user.id,
                      'slot': entry.slot,
                      'label': entry.label,
                      'event': entry.event,
                      'test': entry.test,
                      'occurred_at': entry.dateTime!.toUtc().toIso8601String(),
                    })
                .toList(),
            onConflict: 'user_id,slot,event,occurred_at',
            ignoreDuplicates: true,
          )
          .timeout(const Duration(seconds: 5));
      syncError = null;
    } catch (error) {
      syncError = error.toString();
    }
  }

  @override
  Future<void> clear() async {
    final user = client.auth.currentUser;
    if (user != null) {
      await client
          .from('pillbox_events')
          .delete()
          .eq('user_id', user.id)
          .timeout(const Duration(seconds: 5));
    }
    await local.clear();
    syncError = null;
  }

  LogEntry _fromCloud(Map<String, dynamic> row) {
    final date = DateTime.parse(row['occurred_at'] as String).toLocal();
    final time = date.year.toString().padLeft(4, '0') +
        '-' +
        date.month.toString().padLeft(2, '0') +
        '-' +
        date.day.toString().padLeft(2, '0') +
        ' ' +
        date.hour.toString().padLeft(2, '0') +
        ':' +
        date.minute.toString().padLeft(2, '0') +
        ':' +
        date.second.toString().padLeft(2, '0');
    return LogEntry(
      slot: (row['slot'] as num?)?.toInt() ?? 0,
      label: row['label'] as String? ?? '',
      event: row['event'] as String? ?? 'opened',
      test: row['test'] == true,
      time: time,
    );
  }
}

import 'dart:developer';
import 'package:conquest/core/network/api_client.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TimezoneService {
  static const _manualKey = 'tz_manual';
  static DateTime? _lastSync;

  static const _fallback = [
    'Asia/Kathmandu',
    'Asia/Kolkata',
    'Asia/Dhaka',
    'Asia/Dubai',
    'Asia/Singapore',
    'Asia/Tokyo',
    'Australia/Sydney',
    'Europe/London',
    'Europe/Paris',
    'America/New_York',
    'America/Chicago',
    'America/Los_Angeles',
    'Pacific/Auckland',
  ];

  static Future<String?> current() async {
    try {
      final dynamic tz = await FlutterTimezone.getLocalTimezone();
      return tz is String ? tz : tz.identifier as String;
    } catch (e) {
      log('Timezone read failed: $e', name: 'TimezoneService');
      return null;
    }
  }

  static Future<List<String>> available() async {
    try {
      final dynamic raw = await FlutterTimezone.getAvailableTimezones();
      final list =
          (raw as List)
              .map((e) => e is String ? e : (e as dynamic).identifier as String)
              .where((e) => e.contains('/'))
              .toSet()
              .toList()
            ..sort();
      return list.isEmpty ? _fallback : list;
    } catch (e) {
      log('Timezone list failed: $e', name: 'TimezoneService');
      return _fallback;
    }
  }

  static Future<bool> isManual() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_manualKey) ?? false;
  }

  static Future<void> setManual(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_manualKey, value);
  }

  static Future<void> sync() async {
    if (await isManual()) return;

    final now = DateTime.now();
    if (_lastSync != null &&
        now.difference(_lastSync!) < const Duration(hours: 1)) {
      return;
    }
    _lastSync = now;

    try {
      final name = await current();
      if (name == null) return;
      await ApiClient.instance.put(
        '/users/me/timezone',
        data: {'timezone': name},
      );
    } catch (e) {
      log('Timezone sync failed: $e', name: 'TimezoneService');
    }
  }
}
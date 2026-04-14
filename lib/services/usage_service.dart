import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';

class UsageService {
  static final UsageService _instance = UsageService._internal();
  factory UsageService() => _instance;
  UsageService._internal();

  String _todayKey() {
    final today = DateTime.now().toLocal().toString().substring(0, 10);
    return 'api_calls_$today';
  }

  String _todayKeywordKey() {
    final today = DateTime.now().toLocal().toString().substring(0, 10);
    return 'keyword_calls_$today';
  }

  // ── 通常提案カウンター ──────────────────────────────

  Future<int> getTodayCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_todayKey()) ?? 0;
  }

  Future<bool> canUseToday() async {
    final count = await getTodayCount();
    return count < freeApiCallLimit;
  }

  Future<int> increment() async {
    final prefs = await SharedPreferences.getInstance();
    final key = _todayKey();
    final current = prefs.getInt(key) ?? 0;
    final next = current + 1;
    await prefs.setInt(key, next);
    return next;
  }

  Future<int> getRemainingCount() async {
    final count = await getTodayCount();
    final remaining = freeApiCallLimit - count;
    return remaining < 0 ? 0 : remaining;
  }

  // ── キーワード提案カウンター ────────────────────────

  Future<int> getTodayKeywordCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_todayKeywordKey()) ?? 0;
  }

  Future<bool> canUseKeywordToday() async {
    final count = await getTodayKeywordCount();
    return count < freeKeywordCallLimit;
  }

  Future<int> incrementKeyword() async {
    final prefs = await SharedPreferences.getInstance();
    final key = _todayKeywordKey();
    final current = prefs.getInt(key) ?? 0;
    final next = current + 1;
    await prefs.setInt(key, next);
    return next;
  }

  Future<int> getRemainingKeywordCount() async {
    final count = await getTodayKeywordCount();
    final remaining = freeKeywordCallLimit - count;
    return remaining < 0 ? 0 : remaining;
  }
}

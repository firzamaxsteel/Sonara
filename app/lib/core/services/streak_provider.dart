import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StreakState {
  static const int maxHealsPerMonth = 5;

  final int streakDays;
  final bool litToday;
  final bool needsHeal;
  final int healsUsedThisMonth;
  final String lastActiveDate;

  const StreakState({
    this.streakDays = 0,
    this.litToday = false,
    this.needsHeal = false,
    this.healsUsedThisMonth = 0,
    this.lastActiveDate = '',
  });

  int get healsRemaining =>
      (maxHealsPerMonth - healsUsedThisMonth).clamp(0, maxHealsPerMonth);

  bool get canHeal => needsHeal && streakDays > 0 && healsRemaining > 0;

  StreakState copyWith({
    int? streakDays,
    bool? litToday,
    bool? needsHeal,
    int? healsUsedThisMonth,
    String? lastActiveDate,
  }) {
    return StreakState(
      streakDays: streakDays ?? this.streakDays,
      litToday: litToday ?? this.litToday,
      needsHeal: needsHeal ?? this.needsHeal,
      healsUsedThisMonth: healsUsedThisMonth ?? this.healsUsedThisMonth,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
    );
  }
}

class StreakNotifier extends StateNotifier<StreakState> {
  static const _kDays = 'sonara_streak_days_v1';
  static const _kLastDate = 'sonara_streak_last_date_v1';
  static const _kHealsUsed = 'sonara_streak_heals_used_v1';
  static const _kHealsMonth = 'sonara_streak_heals_month_v1';

  StreakNotifier() : super(const StreakState()) {
    _load();
  }

  String _dateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _monthKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$y-$m';
  }

  DateTime? _parseDate(String raw) {
    final parts = raw.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final curMonth = _monthKey(today);

      int days = prefs.getInt(_kDays) ?? 0;
      final lastRaw = prefs.getString(_kLastDate) ?? '';
      final savedMonth = prefs.getString(_kHealsMonth) ?? '';
      int healsUsed = savedMonth == curMonth ? (prefs.getInt(_kHealsUsed) ?? 0) : 0;

      if (savedMonth != curMonth) {
        await prefs.setString(_kHealsMonth, curMonth);
        await prefs.setInt(_kHealsUsed, 0);
      }

      bool litToday = false;
      bool needsHeal = false;

      if (lastRaw.isNotEmpty) {
        final lastDt = _parseDate(lastRaw);
        if (lastDt != null) {
          final diff = today.difference(lastDt).inDays;
          if (diff == 0) {
            litToday = true;
          } else if (diff == 1) {
            litToday = false;
            needsHeal = false;
          } else if (diff > 1 && days > 0) {
            // Missed one or more days: TikTok-style heal available up to 5x/month
            litToday = false;
            needsHeal = true;
          }
        }
      }

      if (mounted) {
        state = StreakState(
          streakDays: days,
          litToday: litToday,
          needsHeal: needsHeal,
          healsUsedThisMonth: healsUsed,
          lastActiveDate: lastRaw,
        );
      }
    } catch (_) {}
  }

  Future<void> _persist(StreakState s) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      await prefs.setInt(_kDays, s.streakDays);
      await prefs.setString(_kLastDate, s.lastActiveDate);
      await prefs.setInt(_kHealsUsed, s.healsUsedThisMonth);
      await prefs.setString(_kHealsMonth, _monthKey(now));
    } catch (_) {}
  }

  /// Called when the user plays a song today.
  Future<void> recordListenToday() async {
    if (state.litToday) return;
    final now = DateTime.now();
    final todayStr = _dateKey(now);

    int nextDays;
    if (state.needsHeal) {
      // User started fresh without healing first
      nextDays = 1;
    } else {
      nextDays = state.streakDays + 1;
    }

    final next = state.copyWith(
      streakDays: nextDays,
      litToday: true,
      needsHeal: false,
      lastActiveDate: todayStr,
    );
    state = next;
    await _persist(next);
  }

  /// TikTok-style Streak Heal (up to 5 times per month).
  Future<bool> healStreak() async {
    if (!state.canHeal) return false;
    final now = DateTime.now();
    final todayStr = _dateKey(now);

    final next = state.copyWith(
      streakDays: state.streakDays + 1,
      litToday: true,
      needsHeal: false,
      healsUsedThisMonth: state.healsUsedThisMonth + 1,
      lastActiveDate: todayStr,
    );
    state = next;
    await _persist(next);
    return true;
  }
}

final streakProvider =
    StateNotifierProvider<StreakNotifier, StreakState>((ref) {
  return StreakNotifier();
});

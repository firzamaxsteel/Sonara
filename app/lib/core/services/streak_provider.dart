import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/auth_provider.dart';
import 'sonara_vault.dart';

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
  final String _userId;

  StreakNotifier(this._userId) : super(const StreakState()) {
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
      final raw = await SonaraVault.readUserJson(_userId, 'streak.json');
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final curMonth = _monthKey(today);

      int days = 0;
      String lastRaw = '';
      String savedMonth = '';
      int healsUsed = 0;

      if (raw is Map<String, dynamic>) {
        days = (raw['streakDays'] as num?)?.toInt() ?? 0;
        lastRaw = (raw['lastActiveDate'] as String?) ?? '';
        savedMonth = (raw['healsMonth'] as String?) ?? '';
        healsUsed = savedMonth == curMonth
            ? ((raw['healsUsed'] as num?)?.toInt() ?? 0)
            : 0;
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
      await SonaraVault.writeUserJson(_userId, 'streak.json', {
        'streakDays': s.streakDays,
        'lastActiveDate': s.lastActiveDate,
        'healsUsed': s.healsUsedThisMonth,
        'healsMonth': _monthKey(DateTime.now()),
      });
    } catch (_) {}
  }

  Future<void> recordListenToday() async {
    if (state.litToday) return;
    final now = DateTime.now();
    final todayStr = _dateKey(now);
    final nextDays = state.needsHeal ? 1 : state.streakDays + 1;

    final next = state.copyWith(
      streakDays: nextDays,
      litToday: true,
      needsHeal: false,
      lastActiveDate: todayStr,
    );
    state = next;
    await _persist(next);
  }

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
  final userId = ref.watch(authProvider.select((a) => a.session.userId));
  return StreakNotifier(userId);
});

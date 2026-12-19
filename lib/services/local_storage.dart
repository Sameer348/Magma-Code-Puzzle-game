import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'level_service.dart';

/// Best result for one level.
class LevelRecord {
  const LevelRecord(this.stars, this.score, this.crystals);
  final int stars;
  final int score;
  final int crystals;
}

/// Progress and settings, kept only on this device (SharedPreferences).
class LocalStorage extends ChangeNotifier {
  LocalStorage._();
  static final LocalStorage instance = LocalStorage._();

  static const _progressKey = 'progress_v1';

  SharedPreferences? _prefs;
  final Map<int, LevelRecord> _records = {};

  double musicVolume = 0.6;
  double sfxVolume = 0.8;
  bool muted = false;
  bool haptics = true;
  bool hints = true;
  bool reducedEffects = false;

  Future<void> load() async {
    final p = _prefs = await SharedPreferences.getInstance();
    musicVolume = (p.getDouble('musicVolume') ?? musicVolume).clamp(0, 1);
    sfxVolume = (p.getDouble('sfxVolume') ?? sfxVolume).clamp(0, 1);
    muted = p.getBool('muted') ?? muted;
    haptics = p.getBool('haptics') ?? haptics;
    hints = p.getBool('hints') ?? hints;
    reducedEffects = p.getBool('reducedEffects') ?? reducedEffects;
    _records.clear();
    String? raw;
    try {
      raw = p.getString(_progressKey);
      if (raw != null) {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        m.forEach((k, v) {
          final n = int.parse(k);
          final r = (v as List).cast<int>();
          if (n >= 1 && n <= LevelService.total && r.length == 3) {
            _records[n] = LevelRecord(r[0].clamp(1, 3), r[1], r[2]);
          }
        });
      }
    } catch (e) {
      // Corrupt save: keep the backup so nothing is silently lost.
      debugPrint('Progress unreadable, starting fresh: $e');
      if (raw != null) await p.setString('${_progressKey}_corrupt', raw);
      _records.clear();
    }
    notifyListeners();
  }

  LevelRecord? record(int n) => _records[n];
  bool isCompleted(int n) => _records.containsKey(n);
  bool isUnlocked(int n) => n == 1 || isCompleted(n - 1);
  bool isWorldUnlocked(int w) =>
      isUnlocked((w - 1) * LevelService.perWorld + 1);

  int get completedCount => _records.length;
  int get totalStars => _records.values.fold(0, (a, r) => a + r.stars);
  int get totalCrystals => _records.values.fold(0, (a, r) => a + r.crystals);

  int worldCompleted(int w) => [
    for (var i = 1; i <= LevelService.perWorld; i++)
      (w - 1) * LevelService.perWorld + i,
  ].where(isCompleted).length;

  int worldStars(int w) => [
    for (var i = 1; i <= LevelService.perWorld; i++)
      _records[(w - 1) * LevelService.perWorld + i]?.stars ?? 0,
  ].fold(0, (a, b) => a + b);

  /// First unlocked level not yet completed, or the last level.
  int get nextLevel {
    for (var n = 1; n <= LevelService.total; n++) {
      if (!isCompleted(n)) return n;
    }
    return LevelService.total;
  }

  /// Saves a win, keeping the best of each value. True if anything improved.
  Future<bool> recordWin(int n, int stars, int score, int crystals) async {
    final old = _records[n];
    final best = LevelRecord(
      old == null || stars > old.stars ? stars : old.stars,
      old == null || score > old.score ? score : old.score,
      old == null || crystals > old.crystals ? crystals : old.crystals,
    );
    final improved =
        old == null || best.score > old.score || best.stars > old.stars;
    _records[n] = best;
    notifyListeners();
    await _prefs?.setString(
      _progressKey,
      jsonEncode({
        for (final e in _records.entries)
          '${e.key}': [e.value.stars, e.value.score, e.value.crystals],
      }),
    );
    return improved;
  }

  Future<void> saveSettings() async {
    final p = _prefs;
    notifyListeners();
    if (p == null) return;
    await p.setDouble('musicVolume', musicVolume);
    await p.setDouble('sfxVolume', sfxVolume);
    await p.setBool('muted', muted);
    await p.setBool('haptics', haptics);
    await p.setBool('hints', hints);
    await p.setBool('reducedEffects', reducedEffects);
  }

  Future<void> resetProgress() async {
    _records.clear();
    notifyListeners();
    await _prefs?.remove(_progressKey);
  }
}

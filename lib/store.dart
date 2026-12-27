import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'cafe.dart';

const winPay = 30, movePay = 5, extraMoves = 5, extraCost = 60, spoonCost = 90, stirCost = 60;

/// Settings and progress. Everything stays on this device.
class Store extends ChangeNotifier {
  Store(this._p) {
    Object? raw;
    try {
      raw = jsonDecode(_p.getString('save') ?? '{}');
    } on Object {
      raw = null; // unreadable save: start fresh
    }
    final m = raw is Map ? raw : const {};
    int whole(String k, int d, [int hi = 9999999]) => m[k] is int ? (m[k] as int).clamp(0, hi) : d;
    _stars = whole('stars', 0);
    _coins = whole('coins', 100);
    _level = whole('level', 0);
    _spoons = whole('spoons', 3);
    _stirs = whole('stirs', 2);
    _told = whole('told', 0, areas.length * 2);
    final s = m['styles'], ok = s is String && s.length == areas.length * slotsPerArea;
    _styles = [for (var i = 0; i < areas.length * slotsPerArea; i++) ok ? (int.tryParse(s[i]) ?? undone).clamp(0, undone) : undone];
  }
  final SharedPreferences _p;
  late int _stars, _coins, _level, _spoons, _stirs, _told;
  late List<int> _styles;

  int get stars => _stars;
  int get coins => _coins;
  int get level => _level;
  int get spoons => _spoons;
  int get stirs => _stirs;

  /// How many story scenes have been seen: an opening and a closing one for each area.
  int get told => _told;
  List<int> styles(int area) => List.unmodifiable(_styles.sublist(area * slotsPerArea, (area + 1) * slotsPerArea));
  int done(int area) => styles(area).where((s) => s != undone).length;
  bool finished(int area) => done(area) == slotsPerArea;
  bool isOpen(int area) => area == 0 || finished(area - 1);

  /// The area being worked on now; the last one when all are finished.
  int get current => [for (var a = 0; a < areas.length; a++) if (!finished(a)) a, areas.length - 1].first;
  bool get allDone => finished(areas.length - 1);

  /// Whether some job can be paid for right now.
  bool get canWork => [for (final (n, s) in styles(current).indexed) if (s == undone && starCosts[n] <= _stars) n].isNotEmpty;

  /// One write for everything, so stars and rooms can never disagree.
  void _save() {
    _p.setString('save', jsonEncode({'stars': _stars, 'coins': _coins, 'level': _level, 'spoons': _spoons, 'stirs': _stirs, 'told': _told, 'styles': _styles.join()})).ignore();
    notifyListeners();
  }

  void win(int movesLeft) {
    _stars++;
    _coins += winPay + movesLeft * movePay;
    _level++;
    _save();
  }

  bool spend(int cost) {
    if (_coins < cost) return false;
    _coins -= cost;
    _save();
    return true;
  }

  /// Pays for a job the first time; changing the style later is free.
  bool restore(int area, int slot, int style) {
    final i = area * slotsPerArea + slot, first = _styles[i] == undone;
    if (first && (_stars < starCosts[slot] || !isOpen(area))) return false;
    if (first) _stars -= starCosts[slot];
    _styles[i] = style;
    if (first && finished(area)) {
      _spoons++;
      _stirs++;
    }
    _save();
    return true;
  }

  /// Uses a helper, buying it first when there is none left.
  bool useSpoon() {
    if (_spoons == 0 && !spend(spoonCost)) return false;
    if (_spoons > 0) _spoons--;
    _save();
    return true;
  }

  bool useStir() {
    if (_stirs == 0 && !spend(stirCost)) return false;
    if (_stirs > 0) _stirs--;
    _save();
    return true;
  }

  void tell() {
    _told++;
    _save();
  }

  bool _b(String k, bool d) => _p.get(k) is bool ? _p.getBool(k)! : d;
  void _set(String k, bool v) {
    _p.setBool(k, v).ignore();
    notifyListeners();
  }

  bool get sfx => _b('sfx', true);
  set sfx(bool v) => _set('sfx', v);
  bool get music => _b('music', true);
  set music(bool v) => _set('music', v);
  bool get buzz => _b('buzz', true);
  set buzz(bool v) => _set('buzz', v);

  /// No shaking, fewer sparks and a still scene.
  bool get calm => _b('calm', false);
  set calm(bool v) => _set('calm', v);

  void reset() {
    _stars = _level = _told = 0;
    _coins = 100;
    _spoons = 3;
    _stirs = 2;
    _styles = List.filled(areas.length * slotsPerArea, undone);
    _save();
  }
}

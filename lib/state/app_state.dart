import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/storage_service.dart';
import '../services/export_service.dart' show SyncClient;
import '../services/sync_prefs.dart';
import 'dart:io' show Platform;

/// State toàn cục: cache các entity + expose methods CRUD.
/// UI đọc AppState, gọi methods → tự động refresh.
class AppState extends ChangeNotifier {
  final _storage = StorageService();

  AppSettings _settings = AppSettings();
  List<Checklist> _checklists = [];
  List<Setup> _setups = [];
  List<Trade> _trades = [];

  // Sync
  bool _serverRunning = false;
  String? _serverUrl;
  bool get serverRunning => _serverRunning;
  set serverRunning(bool v) {
    _serverRunning = v;
    notifyListeners();
  }
  String? get serverUrl => _serverUrl;
  set serverUrl(String? v) {
    _serverUrl = v;
    notifyListeners();
  }
  bool _syncing = false;
  bool get syncing => _syncing;
  set syncing(bool v) {
    _syncing = v;
    notifyListeners();
  }

  AppSettings get settings => _settings;
  List<Checklist> get checklists => _checklists;
  List<Setup> get setups => _setups;
  List<Trade> get trades => _trades;

  List<Checklist> get activeChecklists =>
      _checklists.where((c) => c.nodes.isNotEmpty).toList();

  bool isDesktop() {
    try {
      return Platform.isLinux || Platform.isWindows || Platform.isMacOS;
    } catch (_) {
      return false;
    }
  }

  Future<void> reloadAll() async {
    _settings = await _storage.loadSettings();
    _checklists = await _storage.loadChecklists();
    _setups = await _storage.loadSetups();
    _trades = await _storage.loadTrades();
    _trades.sort((a, b) => b.entryTime.compareTo(a.entryTime));
    notifyListeners();
  }

  Future<void> init() async {
    _settings = await _storage.loadSettings();
    _checklists = await _storage.loadChecklists();
    if (_checklists.isEmpty) {
      final defaultC = _storage.defaultChecklist();
      await _storage.saveChecklist(defaultC);
      _checklists.add(defaultC);
    }
    _setups = await _storage.loadSetups();
    if (_setups.isEmpty) {
      // Tạo setup mặc định liên kết checklist default
      final setup = Setup(
        id: await _storage.newId(),
        name: 'SMC Standard',
        description:
            'Setup SMC chuẩn: POI + Liquidity + Structure, risk ≤ 2%.',
        currencyPair: 'EURUSD',
        timeframe: '1H',
        bias: 'LONG',
        checklistId: _checklists.first.id,
        winRateThreshold: 50,
      );
      await _storage.saveSetup(setup);
      _setups.add(setup);
    }
    _trades = await _storage.loadTrades();
    _trades.sort((a, b) => b.entryTime.compareTo(a.entryTime));
    notifyListeners();

    // ngầm pull từ PC nếu đã cấu hình (không chặn UI)
    _tryAutoPull();
  }

  /// Tự động kéo dữ liệu PC về khi mở app (nếu đã từng lưu URL).
  Future<void> _tryAutoPull() async {
    try {
      final url = await SyncPrefs.getUrl();
      if (url != null && url.isNotEmpty) {
        await SyncClient().pull(url);
        await reloadAll();
      }
    } catch (_) {
      // offline / PC chưa bật server → bỏ qua
    }
  }

  // ---------- SETTINGS ----------
  Future<void> saveSettings(AppSettings s) async {
    await _storage.saveSettings(s);
    _settings = s;
    notifyListeners();
  }

  // ---------- CHECKLIST ----------
  Checklist? findChecklist(String? id) {
    if (id == null) return null;
    for (final c in _checklists) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> addChecklist(Checklist c) async {
    await _storage.saveChecklist(c);
    _checklists.add(c);
    notifyListeners();
  }

  Future<void> updateChecklist(Checklist c) async {
    await _storage.saveChecklist(c);
    for (int i = 0; i < _checklists.length; i++) {
      if (_checklists[i].id == c.id) {
        _checklists[i] = c;
        break;
      }
    }
    notifyListeners();
  }

  Future<void> deleteChecklist(String id) async {
    await _storage.deleteChecklist(id);
    _checklists.removeWhere((c) => c.id == id);
    notifyListeners();
  }

  // ---------- SETUP ----------
  Setup? findSetup(String? id) {
    if (id == null) return null;
    for (final s in _setups) {
      if (s.id == id) return s;
    }
    return null;
  }

  List<Setup> get activeSetups =>
      _setups.where((s) => s.status == 'ACTIVE').toList();

  Future<void> addSetup(Setup s) async {
    await _storage.saveSetup(s);
    _setups.add(s);
    notifyListeners();
  }

  Future<void> updateSetup(Setup s) async {
    await _storage.saveSetup(s);
    for (int i = 0; i < _setups.length; i++) {
      if (_setups[i].id == s.id) {
        _setups[i] = s;
        break;
      }
    }
    notifyListeners();
  }

  Future<void> deleteSetup(String id) async {
    await _storage.deleteSetup(id);
    _setups.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  // ---------- TRADES ----------
  String newTradeId() => _storage.newId();

  Future<void> addTrade(Trade t) async {
    await _storage.saveTrade(t);
    _trades.insert(0, t);
    notifyListeners();
  }

  Future<void> updateTrade(Trade t) async {
    await _storage.saveTrade(t);
    for (int i = 0; i < _trades.length; i++) {
      if (_trades[i].id == t.id) {
        _trades[i] = t;
        break;
      }
    }
    _trades.sort((a, b) => b.entryTime.compareTo(a.entryTime));
    notifyListeners();
  }

  Future<void> deleteTrade(String id) async {
    await _storage.deleteTrade(id);
    _trades.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  // ---------- WIN PROBABILITY (đánh giá theo lịch sử) ----------
  /// Ước tính xác suất thắng của 1 lệnh dựa trên các "feature" đã chọn
  /// trong checklist (tính theo lịch sử các lệnh đã đóng tương tự).
  WinEstimate estimateWinProbability(
    String setupId,
    Map<String, String> selectedOptions,
    List<Trade> closedTrades,
  ) {
    // Feature key: lấy các option đã chọn trong checklist làm "nét"
    final keys = selectedOptions.keys.toList()..sort();
    final key = keys.join('|');

    int similar = 0;
    int wins = 0;
    double totalPnl = 0;

    for (final t in closedTrades) {
      if (t.setupId != setupId) continue;
      if (t.exitTime == null) continue; // chỉ lệnh đã đóng
      // So khớp: cùng setup + cùng combo option đã chọn (hoặc 1 subset)
      if (t.notes != null && t.notes!.contains('FEATURE:$key')) {
        similar++;
        if (t.winLoss == WinLoss.WIN) wins++;
        totalPnl += t.pnl;
      }
    }

    final p = similar > 0 ? wins / similar : 0.5; // default 50% nếu chưa có data
    return WinEstimate(
      probability: similar == 0 ? null : p,
      similarTrades: similar,
      avgPnl: similar == 0 ? 0 : totalPnl / similar,
    );
  }
}

class WinEstimate {
  final double? probability; // null = chưa đủ data
  final int similarTrades;
  final double avgPnl;

  WinEstimate({this.probability, required this.similarTrades, required this.avgPnl});

  String get display {
    if (probability == null) return 'Chưa đủ data tham chiếu';
    return 'Xác suất ước tính: ${(probability! * 100).toStringAsFixed(0)}% ($similarTrades lệnh tương tự)';
  }
}
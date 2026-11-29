import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';

/// Lưu dữ liệu dạng JSON file trong thư mục application documents.
/// Ưu điểm: cross-platform (Linux/Win/Android/iOS) + đồng bộ nội bộ
/// chỉ cần copy/so sánh thư mục `note-fx-data` (file-level sync, không cần internet).
class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  final _uuid = const Uuid();

  Directory? _dataDir;

  Future<Directory> get dataDir async {
    if (_dataDir != null) return _dataDir!;
    final appDoc = await getApplicationDocumentsDirectory();
    _dataDir = Directory('${appDoc.path}/note-fx-data');
    if (!await _dataDir!.exists()) {
      await _dataDir!.create(recursive: true);
    }
    return _dataDir!;
  }

  Future<void> _ensureSubdirs() async {
    final dir = await dataDir;
    for (final sub in ['checklists', 'setups', 'trades']) {
      final d = Directory('${dir.path}/$sub');
      if (!await d.exists()) await d.create(recursive: true);
    }
  }

  String newId() => _uuid.v4();

  // ================= SETTINGS =================

  Future<AppSettings> loadSettings() async {
    final dir = await dataDir;
    final f = File('${dir.path}/settings.json');
    if (!await f.exists()) {
      return AppSettings();
    }
    final json = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
    return AppSettings.fromJson(json);
  }

  Future<void> saveSettings(AppSettings s) async {
    final dir = await dataDir;
    await File('${dir.path}/settings.json').writeAsString(jsonEncode(s.toJson()));
  }

  // ================= CHECKLISTS =================

  Future<List<Checklist>> loadChecklists() async {
    final dir = await dataDir;
    final d = Directory('${dir.path}/checklists');
    if (!await d.exists()) return [];
    final files = d.listSync().whereType<File>().toList();
    return [
      for (final f in files)
        Checklist.fromJson(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>),
    ];
  }

  Future<void> saveChecklist(Checklist c) async {
    await _ensureSubdirs();
    final dir = await dataDir;
    c.updatedAt = DateTime.now();
    c.version += 1;
    final f = File('${dir.path}/checklists/${c.id}.json');
    await f.writeAsString(const JsonEncoder.withIndent('  ').convert(c.toJson()));
  }

  Future<void> deleteChecklist(String id) async {
    final dir = await dataDir;
    final f = File('${dir.path}/checklists/$id.json');
    if (await f.exists()) await f.delete();
  }

  Checklist defaultChecklist() {
    return Checklist(
      id: 'checklist-default',
      name: 'ENTRY CHECKLIST (SMC 8 bước)',
      description:
          'Mặc định theo mẫu trading-tips-checklist. Có thể tự do thêm/xóa/sửa điều kiện.',
      threshold: 80.0,
      nodes: [
        CheckNode(id: 'n1', label: 'Bối cảnh 4H đang là gì?', type: NodeType.question, weight: 15, order: 1, valueType: 'single_choice', options: [
          OptionNode(id: 'n1-up', label: 'Up Trend'),
          OptionNode(id: 'n1-down', label: 'Down Trend'),
          OptionNode(id: 'n1-range', label: 'Range Structure'),
        ]),
        CheckNode(id: 'n2', label: 'Hướng giao dịch ưu tiên là gì?', type: NodeType.question, weight: 15, order: 2, valueType: 'single_choice', options: [
          OptionNode(id: 'n2-sell', label: 'Only SELL'),
          OptionNode(id: 'n2-buy', label: 'Only BUY'),
          OptionNode(id: 'n2-stb', label: 'SELL to BUY'),
          OptionNode(id: 'n2-bts', label: 'BUY to SELL'),
        ]),
        CheckNode(id: 'n3', label: 'Giá đang ở vùng nào?', type: NodeType.question, weight: 10, order: 3, valueType: 'single_choice', options: [
          OptionNode(id: 'n3-disc', label: 'Discount Zone'),
          OptionNode(id: 'n3-prem', label: 'Premium Zone'),
        ]),
        CheckNode(id: 'n4', label: 'POI có đủ chất lượng không?', type: NodeType.question, weight: 20, order: 4, valueType: 'multiple_choice', options: [
          OptionNode(id: 'n4-1', label: 'Nằm ở vùng ưu tiên (Discount/Premium)'),
          OptionNode(id: 'n4-2', label: 'Có FVG/Imbalance hỗ trợ'),
          OptionNode(id: 'n4-3', label: 'POI chưa bị khai thác'),
          OptionNode(id: 'n4-4', label: 'POI tạo ra sự phá vỡ cấu trúc (BOS)'),
          OptionNode(id: 'n4-5', label: 'Gần POI không có POI/liquidity khác'),
        ]),
        CheckNode(id: 'n5', label: 'Liquidity nằm ở đâu?', type: NodeType.question, weight: 10, order: 5, valueType: 'single_choice', options: [
          OptionNode(id: 'n5-above', label: 'Trên POI'),
          OptionNode(id: 'n5-below', label: 'Dưới POI'),
          OptionNode(id: 'n5-ind', label: 'Độc lập (đỉnh/đáy minor)'),
          OptionNode(id: 'n5-none', label: 'Chưa thấy chỗ nào'),
        ]),
        CheckNode(id: 'n6', label: 'Chờ giá phản ứng tại POI thế nào?', type: NodeType.question, weight: 15, order: 6, valueType: 'multiple_choice', options: [
          OptionNode(id: 'n6-sweep', label: 'Quét liquidity múc'),
          OptionNode(id: 'n6-swing', label: 'Quét liquidity + tạo đỉnh/đáy'),
          OptionNode(id: 'n6-llhh', label: 'Tạo đáy/đỉnh'),
          OptionNode(id: 'n6-confirm', label: 'Tạo đáy/đỉnh + Confirm'),
          OptionNode(id: 'n6-struct', label: 'Bắt buộc có internal structure'),
          OptionNode(id: 'n6-fail', label: 'Fail Break'),
        ]),
        CheckNode(
          id: 'n7',
          label: 'Mạo hiểm bao nhiêu vốn với entry này?',
          type: NodeType.quantitative,
          weight: 10,
          order: 7,
          valueType: 'single_choice',
          quantitativeConfig: QuantitativeConfig(
            metricType: 'risk_percent',
            thresholdType: 'less_than',
            thresholdValue: 2.0,
          ),
          options: [
            OptionNode(id: 'n7-1', label: 'Risk ≤ 1% vốn'),
            OptionNode(id: 'n7-2', label: 'Risk ≤ 2% vốn'),
            OptionNode(id: 'n7-all', label: 'All in (cảnh báo!)'),
          ],
        ),
        CheckNode(
          id: 'n8',
          label: 'Khi nào giá đáp ứng toàn bộ điều kiện VẪN BỎ ENTRY?',
          type: NodeType.veto,
          weight: 0,
          order: 8,
          vetoMessage: 'Đủ điều kiện nhưng chạm veto → hủy entry.',
          options: [
            OptionNode(id: 'n8-mind', label: 'Tâm lý hôm nay quá bất ổn'),
            OptionNode(id: 'n8-stop', label: 'Vừa stop loss liên tiếp 2+ lệnh'),
            OptionNode(id: 'n8-break', label: 'Không phá qua được đỉnh/đáy chính'),
            OptionNode(id: 'n8-signal', label: 'Signal trong range nhiễu'),
            OptionNode(id: 'n8-news', label: 'Sắp tin đỏ (high-impact news)'),
            OptionNode(id: 'n8-session', label: 'Giao phiên, spread giãn'),
          ],
        ),
      ],
    );
  }

  // ================= SETUPS =================

  Future<List<Setup>> loadSetups() async {
    final dir = await dataDir;
    final d = Directory('${dir.path}/setups');
    if (!await d.exists()) return [];
    final files = d.listSync().whereType<File>().toList();
    return [
      for (final f in files)
        Setup.fromJson(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>),
    ];
  }

  Future<void> saveSetup(Setup s) async {
    await _ensureSubdirs();
    final dir = await dataDir;
    s.updatedAt = DateTime.now();
    final f = File('${dir.path}/setups/${s.id}.json');
    await f.writeAsString(const JsonEncoder.withIndent('  ').convert(s.toJson()));
  }

  Future<void> deleteSetup(String id) async {
    final dir = await dataDir;
    final f = File('${dir.path}/setups/$id.json');
    if (await f.exists()) await f.delete();
  }

  // ================= TRADES =================

  Future<List<Trade>> loadTrades() async {
    final dir = await dataDir;
    final d = Directory('${dir.path}/trades');
    if (!await d.exists()) return [];
    final files = d.listSync().whereType<File>().toList();
    return [
      for (final f in files)
        Trade.fromJson(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>),
    ];
  }

  Future<Trade> loadTrade(String id) async {
    final dir = await dataDir;
    final f = File('${dir.path}/trades/$id.json');
    return Trade.fromJson(jsonDecode(await f.readAsString()) as Map<String, dynamic>);
  }

  Future<void> saveTrade(Trade t) async {
    await _ensureSubdirs();
    final dir = await dataDir;
    t.updatedAt = DateTime.now();
    final f = File('${dir.path}/trades/${t.id}.json');
    await f.writeAsString(const JsonEncoder.withIndent('  ').convert(t.toJson()));
  }

  Future<void> deleteTrade(String id) async {
    final dir = await dataDir;
    final f = File('${dir.path}/trades/$id.json');
    if (await f.exists()) await f.delete();
  }

  // ================= SYNC (file-level, LAN) =================

  /// Toàn bộ dữ liệu thành 1 file JSON duy nhất → gửi qua LAN/QR/email đều được.
  Future<String> exportAllJson() async {
    final settings = await loadSettings();
    final checklists = await loadChecklists();
    final setups = await loadSetups();
    final trades = await loadTrades();
    return jsonEncode({
      'meta': {
        'app': 'note-fx',
        'version': 1,
        'exportedAt': DateTime.now().toIso8601String(),
      },
      'settings': settings.toJson(),
      'checklists': checklists.map((c) => c.toJson()).toList(),
      'setups': setups.map((s) => s.toJson()).toList(),
      'trades': trades.map((t) => t.toJson()).toList(),
    });
  }

  /// Merge JSON từ máy khác. Mỗi entity chỉ ghi đè nếu [remote.updatedAt] mới hơn local.
  Future<int> importAllJson(String jsonContent) async {
    final map = jsonDecode(jsonContent) as Map<String, dynamic>;
    int count = 0;

    // 1) Settings: merge field (không ghi đè toàn bộ)
    if (map['settings'] != null) {
      final remote = AppSettings.fromJson(map['settings'] as Map<String, dynamic>);
      final local = await loadSettings();
      // Gộp: lấy capital cao hơn (an toàn)
      final merged = AppSettings(
        capital: remote.capital > local.capital ? remote.capital : local.capital,
        maxDailyLoss: remote.maxDailyLoss,
        maxConsecutiveLosses: remote.maxConsecutiveLosses,
        currency: remote.currency,
      );
      await saveSettings(merged);
      count++;
    }

    // 2) Checklists: merge theo updatedAt; record mới (không có local) luôn được lưu
    if (map['checklists'] is List) {
      final locals = await loadChecklists();
      final byId = {for (final c in locals) c.id: c};
      for (final c in map['checklists'] as List<dynamic>) {
        final remote = Checklist.fromJson(c as Map<String, dynamic>);
        final local = byId[remote.id];
        if (local == null || remote.updatedAt.isAfter(local.updatedAt)) {
          await saveChecklist(remote);
          count++;
        }
      }
    }

    // 3) Setups: merge theo updatedAt; record mới (không có local) luôn được lưu
    if (map['setups'] is List) {
      final locals = await loadSetups();
      final byId = {for (final s in locals) s.id: s};
      for (final s in map['setups'] as List<dynamic>) {
        final remote = Setup.fromJson(s as Map<String, dynamic>);
        final local = byId[remote.id];
        if (local == null || remote.updatedAt.isAfter(local.updatedAt)) {
          await saveSetup(remote);
          count++;
        }
      }
    }

    // 4) Trades: merge theo updatedAt; record mới (không có local) luôn được lưu
    if (map['trades'] is List) {
      final locals = await loadTrades();
      final byId = {for (final t in locals) t.id: t};
      for (final t in map['trades'] as List<dynamic>) {
        final remote = Trade.fromJson(t as Map<String, dynamic>);
        final local = byId[remote.id];
        if (local == null || remote.updatedAt.isAfter(local.updatedAt)) {
          await saveTrade(remote);
          count++;
        }
      }
    }
    return count;
  }

  /// Xuất ra CSV (dùng khi không có package excel - mobile)
  Future<String> exportTradesCsv() async {
    final trades = await loadTrades();
    final sb = StringBuffer();
    sb.writeln('id,setupId,entryTime,exitTime,pair,direction,lotSize,entryPrice,stopLoss,takeProfit,exitPrice,exitType,pnl,pnlPercent,winLoss,checklistPassed,checklistProgress,vetoTriggered,notes');
    for (final t in trades) {
      sb.writeln([
        t.id, t.setupId, t.entryTime.toIso8601String(), t.exitTime?.toIso8601String() ?? '',
        t.pair, t.direction, t.lotSize, t.entryPrice, t.stopLoss, t.takeProfit,
        t.exitPrice, t.exitType.name, t.pnl, t.pnlPercent, t.winLoss.name,
        t.checklistPassed, t.checklistProgress, t.vetoTriggered,
        (t.notes ?? '').replaceAll(',', ' ').replaceAll('"', "''"),
      ].join(','));
    }
    return sb.toString();
  }
}
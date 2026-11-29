import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:excel/excel.dart' as ex;
import 'package:path_provider/path_provider.dart';
import '../models/models.dart';
import 'storage_service.dart';

/// Xuất Excel (xlsx) + Backup JSON.
class ExportService {
  final StorageService _storage;

  ExportService([StorageService? storage]) : _storage = storage ?? StorageService();

  List<ex.CellValue?> _cells(List<Object?> vals) => vals.map((v) {
        if (v == null) return null;
        if (v is int) return ex.IntCellValue(v);
        if (v is double) return ex.DoubleCellValue(v);
        if (v is num) return ex.DoubleCellValue(v.toDouble());
        return ex.TextCellValue(v.toString());
      }).toList();

  /// Toàn bộ dữ liệu thành 1 chuỗi JSON (backup + sync).
  Future<String> exportAllJson() => _storage.exportAllJson();

  /// Nhập JSON (merge). Trả về số bản ghi đã xử lý.
  Future<int> importAllJson(String jsonContent) =>
      _storage.importAllJson(jsonContent);

  /// Xuất journal ra file .xlsx. Trả về đường dẫn file.
  Future<String> exportTradesToExcel() async {
    final trades = await _storage.loadTrades();

    final workbook = ex.Excel.createExcel();

    // ---- Sheet "Journal" ----
    workbook.appendRow('Journal', _cells([
      'ID',
      'Setup',
      'Ngày vào lệnh',
      'Ngày đóng lệnh',
      'Cặp tiền',
      'Hướng',
      'Lot',
      'Giá vào',
      'SL',
      'TP',
      'Giá đóng',
      'Lý do đóng',
      'Lãi/Lỗ (pips)',
      '% Lãi/Lỗ',
      'Kết quả',
      'Đủ điều kiện',
      'Tiến độ checklist',
      'Chạm veto',
      'Lý do vi phạm',
      'Ghi chú',
    ]));

    for (final t in trades) {
      workbook.appendRow('Journal', _cells([
        t.id,
        t.setupId,
        _fmt(t.entryTime),
        _fmt(t.exitTime),
        t.pair,
        t.direction,
        t.lotSize,
        t.entryPrice,
        t.stopLoss ?? '',
        t.takeProfit ?? '',
        t.exitPrice ?? '',
        t.exitType.name,
        t.pnl,
        t.pnlPercent,
        t.winLoss.name,
        t.checklistPassed ? 'ĐÚNG' : 'SAI',
        t.checklistProgress,
        t.vetoTriggered ? 'CÓ' : 'KHÔNG',
        t.violationReason ?? '',
        t.notes ?? '',
      ]));
    }

    // ---- Sheet "Thống kê" (theo setup) ----
    workbook.appendRow('Thống kê', _cells([
      'Setup',
      'Tổng lệnh',
      'Thắng',
      'Thua',
      'Win rate %',
      'Lãi/Lỗ gộp',
      'Lãi/Lỗ TB',
    ]));

    final bySetup = <String, List<Trade>>{};
    for (final t in trades) {
      bySetup.putIfAbsent(t.setupId, () => []).add(t);
    }
    for (final entry in bySetup.entries) {
      final list = entry.value;
      final wins = list.where((t) => t.winLoss == WinLoss.WIN).length;
      final losses = list.where((t) => t.winLoss == WinLoss.LOSS).length;
      final pnl = list.fold<double>(0.0, (s, t) => s + t.pnl);
      workbook.appendRow('Thống kê', _cells([
        entry.key,
        list.length,
        wins,
        losses,
        list.isEmpty ? 0.0 : wins / list.length,
        pnl,
        list.isEmpty ? 0.0 : pnl / list.length,
      ]));
    }

    // ---- Lưu file ----
    final bytes = workbook.encode();
    if (bytes == null) {
      throw Exception('Không tạo được file Excel');
    }

    final dir = await getApplicationDocumentsDirectory();
    final ts = DateTime.now();
    final stamp =
        '${ts.year}${_p2(ts.month)}${_p2(ts.day)}_${ts.hour}${_p2(ts.minute)}${_p2(ts.second)}';
    final path = '${dir.path}/note-fx-journal_$stamp.xlsx';

    await File(path).writeAsBytes(bytes);
    return path;
  }

  static String _fmt(DateTime? d) {
    if (d == null) return '';
    return '${_p2(d.day)}/${_p2(d.month)}/${d.year} ${_p2(d.hour)}:${_p2(d.minute)}';
  }

  static String _p2(int n) => n.toString().padLeft(2, '0');
}

// ================= SYNC LAN (PC server <-> phone client) =================

/// Máy nào "mở server" sẽ nhận dữ liệu (thường là PC).
/// Phone là client: gọi `pull` để lấy dữ liệu PC về, `push` để gửi dữ liệu phone lên.
class SyncServer {
  HttpServer? _server;
  int _port = 0;

  /// Callback mỗi khi nhận push từ máy khác → UI reload dữ liệu mới từ disk.
  VoidCallback? onPushReceived;

  bool get isRunning => _server != null;

  /// Bật HTTP server (listen IPv4 LAN, port 8790-8798).
  /// Trả về URL máy khác kết nối tới (VD: http://192.168.1.15:8790).
  Future<String> start() async {
    if (_server != null) return _describe(_port);

    HttpServer? srv;
    for (int p = 8790; p < 8799; p++) {
      try {
        srv = await HttpServer.bind(InternetAddress.anyIPv4, p, shared: true);
        _port = p;
        break;
      } catch (_) {
        srv = null;
      }
    }
    if (srv == null) {
      throw Exception('Không thể bật sync server (các port 8790-8798 bị chiếm)');
    }
    _server = srv;

    // Xử lý request nền (không await) để start() trả URL ngay.
    _server!.listen((req) {
      // Mỗi request được xử lý song song; lỗi riêng không làm sập server.
      _handleRequest(req);
    }, onError: (Object _) {
      // Bỏ qua lỗi stream (VD: connection reset) — server vẫn chạy.
    });

    return _describe(_port);
  }

  Future<void> _handleRequest(HttpRequest req) async {
    try {
      final svc = ExportService();
      final path = req.uri.path;
      if (path == '/pull') {
        final all = await svc.exportAllJson();
        req.response
          ..headers.contentType = ContentType.json
          ..write(all)
          ..close();
      } else if (path == '/push') {
        final body = await req.cast<List<int>>().transform(const Utf8Decoder()).join();
        final merged = await svc.importAllJson(body);
        // Dữ liệu mới đã ghi vào disk → thông báo cho UI (AppState.reloadAll)
        onPushReceived?.call();
        req.response
          ..headers.contentType = ContentType.json
          ..write('"$merged"')
          ..close();
      } else if (path == '/health') {
        req.response
          ..write('ok')
          ..close();
      } else {
        req.response
          ..statusCode = 404
          ..write('not found')
          ..close();
      }
    } catch (_) {
      try {
        req.response
          ..statusCode = 500
          ..write('error')
          ..close();
      } catch (_) {}
    }
  }

  Future<String> _describe(int port) async {
    // Tìm IP LAN của máy
    String ip = '127.0.0.1';
    final list = await NetworkInterface.list(type: InternetAddressType.IPv4);
    for (final ni in list) {
      for (final addr in ni.addresses) {
        final a = addr.address;
        if (!a.startsWith('127.') && !a.startsWith('169.')) {
          ip = a;
          break;
        }
      }
      if (ip != '127.0.0.1') break;
    }
    return 'http://$ip:$port';
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  void dispose() {
    _server?.close(force: true);
    _server = null;
  }
}

/// Client: phone gọi tới server trên PC.
class SyncClient {
  /// Kéo dữ liệu từ PC về (merge vào local).
  Future<int> pull(String serverUrl) async {
    final svc = ExportService();
    final client = HttpClient();
    try {
      final req = await client
          .getUrl(Uri.parse(serverUrl.replaceAll(RegExp(r'/$'), '') + '/pull'))
          .timeout(const Duration(seconds: 20));
      final resp = await req.close();
      final body = await utf8.decoder.bind(resp).join();
      if (resp.statusCode != 200) {
        throw Exception('Server lỗi HTTP ${resp.statusCode}');
      }
      return await svc.importAllJson(body);
    } finally {
      client.close();
    }
  }

  /// Đẩy dữ liệu local lên PC (merge).
  Future<int> push(String serverUrl) async {
    final svc = ExportService();
    final all = await svc.exportAllJson();
    final client = HttpClient();
    try {
      final req = await client
          .postUrl(Uri.parse(serverUrl.replaceAll(RegExp(r'/$'), '') + '/push'))
          .timeout(const Duration(seconds: 20));
      req.headers.contentType = ContentType.json;
      req.write(all);
      final resp = await req.close();
      final body = await utf8.decoder.bind(resp).join();
      if (resp.statusCode != 200) {
        throw Exception('Server lỗi HTTP ${resp.statusCode}');
      }
      return int.tryParse(body.replaceAll('"', '')) ?? 0;
    } finally {
      client.close();
    }
  }

  /// Sync 2 chiều: PUSH trước (dữ liệu phone -> PC) rồi PULL (PC -> phone).
  /// Nhờ vậy khi quét QR, lệnh trên phone chắc chắn nạp lên PC trước.
  Future<void> sync(String serverUrl) async {
    await push(serverUrl);
    await pull(serverUrl);
  }
}
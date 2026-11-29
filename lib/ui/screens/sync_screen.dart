import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../../services/export_service.dart';
import '../../services/sync_prefs.dart';
import '../../state/app_state.dart';
import '../widgets/qr_scan_dialog.dart';

class SyncScreen extends StatefulWidget {
  const SyncScreen({super.key});

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  final _server = SyncServer();
  final _client = SyncClient();
  final _urlCtrl = TextEditingController();
  String? _serverUrl;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    SyncPrefs.getUrl().then((url) {
      if (url != null && mounted) _urlCtrl.text = url;
    });
  }

  @override
  void dispose() {
    _server.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  bool get _mounted => mounted;

  Future<void> _toggleServer() async {
    if (!_mounted) return;
    if (_server.isRunning) {
      await _server.stop();
      setState(() => _serverUrl = null);
      return;
    }
    try {
      // Khi phone push dữ liệu lên, PC tự reload để hiển thị ngay.
      _server.onPushReceived = () {
        if (_mounted) {
          context.read<AppState>().reloadAll();
        }
      };
      final url = await _server.start();
      setState(() => _serverUrl = url);
      if (!_mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Server sync đang chạy: $url'),
        ),
      );
    } catch (e) {
      if (!_mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi bật server: $e')),
      );
    }
  }

  Future<void> _copyServerUrl() async {
    if (_serverUrl == null) return;
    await Clipboard.setData(ClipboardData(text: _serverUrl!));
    if (!_mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã copy địa chỉ PC')),
    );
  }

  Future<void> _scanQr() async {
    setState(() => _busy = true);
    try {
      final result = await Navigator.push<String>(
        context,
        MaterialPageRoute(builder: (_) => const QrScanDialog()),
      );
      if (result == null) return;
      final url = result.trim();
      await SyncPrefs.saveUrl(url);
      _urlCtrl.text = url;
      if (!_mounted) return;
      await _syncNow();
    } catch (e) {
      if (!_mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi quét QR: $e')),
      );
    } finally {
      if (_mounted) setState(() => _busy = false);
    }
  }

  Future<void> _syncNow() async {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) {
      if (!_mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nhập hoặc quét địa chỉ PC')),
      );
      return;
    }
    // Lưu lại URL mỗi khi sync
    await SyncPrefs.saveUrl(url);

    setState(() => _busy = true);
    try {
      await _client.sync(url);
      await context.read<AppState>().reloadAll();
      if (!_mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ Đã đồng bộ thành công với $url')),
      );
    } catch (e) {
      if (!_mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi đồng bộ: $e')),
      );
    } finally {
      if (_mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportExcel() async {
    setState(() => _busy = true);
    try {
      final svc = ExportService();
      final path = await svc.exportTradesToExcel();
      if (!_mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã xuất Excel: $path')),
      );
    } catch (e) {
      if (!_mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi xuất Excel: $e')),
      );
    } finally {
      if (_mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportJson() async {
    try {
      final svc = ExportService();
      final json = await svc.exportAllJson();
      if (!_mounted) return;
      if (Platform.isAndroid || Platform.isIOS) {
        final saved = await FilePicker.platform.saveFile(
          dialogTitle: 'Lưu backup JSON',
          fileName: 'note-fx-backup.json',
        );
        if (saved != null) {
          await File(saved).writeAsString(json);
          if (!_mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Đã lưu: $saved')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('JSON backup: hãy dùng trên điện thoại hoặc LAN sync.'),
          ),
        );
      }
    } catch (e) {
      if (!_mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi export: $e')),
      );
    }
  }

  Future<void> _importJson() async {
    if (!(Platform.isAndroid || Platform.isIOS)) {
      if (!_mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Import JSON chỉ dùng trên mobile.')),
      );
      return;
    }
    try {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: 'Chọn file backup JSON',
      );
      final file = result?.files.single;
      if (file == null) return;
      final path = file.path;
      if (path == null) return;
      final content = await File(path).readAsString();
      final count = await ExportService().importAllJson(content);
      await context.read<AppState>().reloadAll();
      if (!_mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã nhập $count bản ghi.')),
      );
    } catch (e) {
      if (!_mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi import: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isMobile = Platform.isAndroid || Platform.isIOS;

    return Scaffold(
      appBar: AppBar(title: const Text('Đồng bộ & Xuất Excel')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            // ===== PHẦN 1: PC SERVER & QR =====
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.laptop,
                          color: _server.isRunning ? Colors.green : Colors.grey,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'PC là máy chủ (Nguồn dữ liệu chính)',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Switch(
                          value: _server.isRunning,
                          onChanged: (_) => _toggleServer(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Bật server trên PC để điện thoại quét mã QR hoặc nhập địa chỉ kết nối.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    if (_serverUrl != null) ...[
                      const SizedBox(height: 12),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: QrImageView(
                            data: _serverUrl!,
                            version: QrVersions.auto,
                            size: 200.0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        color: Colors.green.shade50,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _serverUrl!,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.copy, size: 18),
                              onPressed: _copyServerUrl,
                              tooltip: 'Copy địa chỉ',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ===== PHẦN 2: PHONE KẾT NỐI VÀO PC =====
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kết nối đến PC',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Quét mã QR trên PC hoặc nhập thủ công địa chỉ:',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _urlCtrl,
                            decoration: const InputDecoration(
                              hintText: 'http://192.168.1.x:8790',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                            ),
                          ),
                        ),
                        if (isMobile) ...[
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            onPressed: _busy ? null : _scanQr,
                            icon: const Icon(Icons.qr_code_scanner, size: 18),
                            label: const Text('Quét QR'),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.teal,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _syncNow,
                        icon: _busy
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.sync),
                        label: Text(state.syncing
                            ? 'Đang đồng bộ...'
                            : 'Đồng bộ ngay (Kéo từ PC + Gửi lên PC)'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ===== PHẦN 3: XUẤT / NHẬP DỮ LIỆU =====
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Xuất / Nhập dữ liệu dự phòng',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: _busy ? null : _exportExcel,
                          icon: const Icon(Icons.grid_on),
                          label: const Text('Xuất Excel (.xlsx)'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _exportJson,
                          icon: const Icon(Icons.backup),
                          label: const Text('Xuất JSON'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _importJson,
                          icon: const Icon(Icons.upload_file),
                          label: const Text('Nhập JSON'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

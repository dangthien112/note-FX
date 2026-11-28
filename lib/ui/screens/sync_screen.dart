import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../../services/export_service.dart';
import '../../state/app_state.dart';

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
  void dispose() {
    _server.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleServer() async {
    if (!_mounted) return;
    if (_server.isRunning) {
      await _server.stop();
      setState(() => _serverUrl = null);
      return;
    }
    try {
      final url = await _server.start();
      setState(() => _serverUrl = url);
      if (!_mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Server sync đang chạy: $url — mở app trên phone, vào tab Thống kê → Đồng bộ, nhập địa chỉ này.'),
        ),
      );
    } catch (e) {
      if (!_mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi bật server: $e')),
      );
    }
  }

  bool get _mounted => mounted;

  Future<void> _syncNow() async {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) {
      if (!_mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Nhập địa chỉ PC')));
      return;
    }
    setState(() => _busy = true);
    try {
      await _client.sync(url);
      await context.read<AppState>().reloadAll();
      if (!_mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('✅ Đã đồng bộ với $url')),
      );
    } catch (e) {
      if (!_mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Lỗi đồng bộ: $e')));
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
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Đã xuất Excel: $path')));
    } catch (e) {
      if (!_mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Lỗi xuất Excel: $e')));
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
        // Mobile: dùng file picker để lưu file
        final saved = await FilePicker.platform.saveFile(
          dialogTitle: 'Lưu backup JSON',
          fileName: 'note-fx-backup.json',
        );
        if (saved != null) {
          await File(saved).writeAsString(json);
          if (!_mounted) return;
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Đã lưu: $saved')));
        }
      } else {
        // Desktop: hỏi đường dẫn (cài file_picker cho desktop sau)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'JSON backup: hãy dùng "Đồng bộ từ PC" hoặc export trên điện thoại.'),
          ),
        );
      }
    } catch (e) {
      if (!_mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Lỗi export: $e')));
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
      final result = await FilePicker.platform
          .pickFiles(dialogTitle: 'Chọn file backup JSON');
      final file = result?.files.single;
      if (file == null) return;
      final path = file.path;
      if (path == null) return;
      final content = await File(path).readAsString();
      final count = await ExportService().importAllJson(content);
      await context.read<AppState>().reloadAll();
      if (!_mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Đã nhập $count bản ghi.')));
    } catch (e) {
      if (!_mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Lỗi import: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Đồng bộ & Xuất Excel')),
      body: Padding(
      padding: const EdgeInsets.all(16),
      child: ListView(
        children: [
          // ===== PHẦN PC: CHẠY SERVER =====
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.laptop,
                          color: _server.isRunning ? Colors.green : Colors.grey),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Server đồng bộ (mở trên PC, phone kết nối tới)',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Switch(
                        value: _server.isRunning,
                        onChanged: (_) => _toggleServer(),
                      ),
                    ],
                  ),
                  if (_serverUrl != null) ...[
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
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy, size: 18),
                            onPressed: () {
                              // Copy địa chỉ
                              if (!mounted) return;
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_server.isRunning)
                    const Text(
                      'Phone: mở tab "Đồng bộ" → nhập địa chỉ trên → bấm Đồng bộ.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // ===== PHẦN PHONE: KẾT NỐI VÀO PC =====
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Đồng bộ với PC',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(
                    'Nhập địa chỉ PC (hiển thị khi PC bật server):',
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _urlCtrl,
                          decoration: const InputDecoration(
                            hintText: 'http://192.168.1.15:8790',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed:
                            _busy ? null : _syncNow,
                        icon: _busy
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2))
                            : const Icon(Icons.sync),
                        label: Text(state.syncing ? 'Đang sync...' : 'Đồng bộ'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // ===== EXPORT =====
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Xuất / Nhập dữ liệu',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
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
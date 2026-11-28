import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import 'checklist_editor_screen.dart';

/// Tab 1: Chạy checklist trước khi vào lệnh + form nhập lệnh.
class PlanEntryScreen extends StatefulWidget {
  const PlanEntryScreen({super.key});

  @override
  State<PlanEntryScreen> createState() => _PlanEntryScreenState();
}

class _PlanEntryScreenState extends State<PlanEntryScreen> {
  double _progress = 0;

  void _updateProgress(Checklist checklist) {
    final validNodes = checklist.nodes
        .where((n) => n.enabled && n.weight > 0 && n.type != NodeType.veto)
        .toList();

    int doneCount = 0;
    for (final node in validNodes) {
      if (node.options.isEmpty) {
        doneCount++;
        continue;
      }
      final hasSelected = node.options.any((o) => o.selected);
      if (hasSelected) {
        doneCount++;
      }
    }

    setState(() {
      _progress = validNodes.isEmpty ? 0 : doneCount / validNodes.length;
    });
  }

  bool _hasVeto(Checklist checklist) {
    for (final node in checklist.nodes) {
      if (node.type == NodeType.veto) {
        if (node.options.any((o) => o.selected)) return true;
      }
    }
    return false;
  }

  void _resetAllChecklist() {
    final state = context.read<AppState>();
    if (state.checklists.isNotEmpty) {
      final checklist = state.checklists.first;
      setState(() {
        for (final node in checklist.nodes) {
          for (final opt in node.options) {
            opt.selected = false;
          }
        }
        _progress = 0;
      });
      state.updateChecklist(checklist);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã reset toàn bộ lựa chọn checklist!')),
      );
    }
  }

  void _proceedToTrade(Checklist checklist) {
    if (_hasVeto(checklist)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🔴 CHẠM VETO → HỦY ENTRY!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_progress < 0.8) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Chưa đủ điều kiện (${(_progress * 100).round()}% / 80%)'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TradeEntryScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final checklists = state.checklists;

    if (checklists.isEmpty) {
      return const Center(
        child: Text('Chưa có checklist nào. Hãy tạo trong phần Setup.'),
      );
    }

    final checklist = checklists.first;
    final threshold = 0.80;
    final vetoActive = _hasVeto(checklist);

    return Scaffold(
      appBar: AppBar(
        title: Text('Checklist: ${checklist.name}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, size: 20),
            tooltip: 'Cài đặt checklist',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChecklistEditorScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            tooltip: 'Reset lựa chọn',
            onPressed: _resetAllChecklist,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(
                  value: _progress,
                  minHeight: 8,
                  backgroundColor: Colors.grey[300],
                  color: _progress >= threshold
                      ? Colors.green
                      : const Color(0xFF6366F1),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${(_progress * 100).round()}% điều kiện thỏa mãn'),
                    Text('Yêu cầu: ${(threshold * 100).round()}%'),
                  ],
                ),
                if (vetoActive)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Row(
                      children: [
                        Icon(Icons.block, color: Colors.red[400], size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'CÓ VETO - Đã chọn điều kiện hủy entry',
                          style: TextStyle(color: Colors.red[600]),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: checklist.nodes.length,
              itemBuilder: (context, index) {
                final node = checklist.nodes[index];
                if (!node.enabled) return const SizedBox.shrink();

                final isVeto = node.type == NodeType.veto;

                return Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  elevation: isVeto ? 3 : 1,
                  color: isVeto ? Colors.red[50] : null,
                  child: ExpansionTile(
                    leading: Icon(
                      isVeto ? Icons.block : Icons.check_circle_outline,
                      color: isVeto ? Colors.red : const Color(0xFF6366F1),
                    ),
                    title: Text(node.label),
                    subtitle: node.weight > 0
                        ? Text('${node.weight.round()}% trọng số')
                        : null,
                    children: node.options.map((opt) {
                      if (node.exclusive) {
                        final selectedOpt = node.options
                            .where((o) => o.selected)
                            .map((o) => o.id)
                            .toList();
                        return RadioListTile<String>(
                          value: opt.id,
                          groupValue:
                              selectedOpt.length == 1 ? selectedOpt.first : null,
                          title: Text(opt.label),
                          onChanged: (_) {
                            setState(() {
                              for (final o in node.options) {
                                o.selected = (o.id == opt.id);
                              }
                              _updateProgress(checklist);
                            });
                          },
                        );
                      }
                      return CheckboxListTile(
                        value: opt.selected,
                        title: Text(opt.label),
                        onChanged: (v) {
                          setState(() {
                            opt.selected = v ?? false;
                            _updateProgress(checklist);
                          });
                        },
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _progress >= threshold && !vetoActive
            ? () => _proceedToTrade(checklist)
            : null,
        label: const Text('VÀO LỆNH'),
        icon: const Icon(Icons.play_circle),
      ),
    );
  }
}

/// Form nhập lệnh (chỉ mở được sau khi checklist đạt chuẩn).
class TradeEntryScreen extends StatefulWidget {
  const TradeEntryScreen({super.key});

  @override
  State<TradeEntryScreen> createState() => _TradeEntryScreenState();
}

class _TradeEntryScreenState extends State<TradeEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  String _pair = 'EURUSD';
  String _plan = '';
  String _direction = 'LONG';
  final _entryPriceCtrl = TextEditingController();
  final _lotCtrl = TextEditingController(text: '0.01');
  final _slCtrl = TextEditingController();
  final _tpCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  double get _pipDistance {
    final entry = double.tryParse(_entryPriceCtrl.text) ?? 0;
    final sl = double.tryParse(_slCtrl.text) ?? 0;
    if (entry == 0 || sl == 0) return 0;
    double diff = (_direction == 'LONG') ? (entry - sl) : (sl - entry);
    if (diff < 0) diff = -diff;
    double pipSize = 0.0001;
    if (entry > 100) {
      pipSize = 0.1;
    } else if (entry > 10) {
      pipSize = 0.01;
    }
    return diff / pipSize;
  }

  double _getCalculatedRiskPips() {
    final lot = double.tryParse(_lotCtrl.text) ?? 0.01;
    final pips = _pipDistance;
    return pips * lot * 10;
  }

  void _managePlans() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final state = dialogCtx.watch<AppState>();
          final plans = state.settings.plans;

          return AlertDialog(
            title: const Text('Quản lý Plan vào lệnh'),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: ctrl,
                          decoration: const InputDecoration(
                            labelText: 'Tên plan mới',
                            hintText: 'VD: SMC 4H',
                            isDense: true,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle, color: Color(0xFF6366F1)),
                        onPressed: () {
                          final name = ctrl.text.trim();
                          if (name.isNotEmpty) {
                            final newPlans = List<String>.from(state.settings.plans);
                            if (!newPlans.contains(name)) {
                              newPlans.add(name);
                              state.saveSettings(state.settings.copyWith(plans: newPlans));
                              setState(() => _plan = name);
                              ctrl.clear();
                            }
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  if (plans.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text('Chưa có plan nào.'),
                    )
                  else
                    SizedBox(
                      height: 200,
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: plans.length,
                        itemBuilder: (context, index) {
                          final p = plans[index];
                          return ListTile(
                            dense: true,
                            title: Text(p),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () {
                                final newPlans = List<String>.from(state.settings.plans)..remove(p);
                                state.saveSettings(state.settings.copyWith(plans: newPlans));
                                if (_plan == p) {
                                  setState(() => _plan = '');
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Đóng'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _managePairs() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final state = dialogCtx.watch<AppState>();
          final pairs = state.settings.forexPairs;

          return AlertDialog(
            title: const Text('Quản lý Cặp tiền'),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: ctrl,
                          decoration: const InputDecoration(
                            labelText: 'Cặp tiền mới',
                            hintText: 'VD: XAUUSD',
                            isDense: true,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle, color: Color(0xFF6366F1)),
                        onPressed: () {
                          final name = ctrl.text.trim().toUpperCase();
                          if (name.isNotEmpty) {
                            final newPairs = List<String>.from(state.settings.forexPairs);
                            if (!newPairs.contains(name)) {
                              newPairs.add(name);
                              state.saveSettings(state.settings.copyWith(forexPairs: newPairs));
                              setState(() => _pair = name);
                              ctrl.clear();
                            }
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  if (pairs.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text('Chưa có cặp tiền nào.'),
                    )
                  else
                    SizedBox(
                      height: 200,
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: pairs.length,
                        itemBuilder: (context, index) {
                          final p = pairs[index];
                          return ListTile(
                            dense: true,
                            title: Text(p),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () {
                                final newPairs = List<String>.from(state.settings.forexPairs)..remove(p);
                                state.saveSettings(state.settings.copyWith(forexPairs: newPairs));
                                if (_pair == p) {
                                  setState(() => _pair = newPairs.isNotEmpty ? newPairs.first : 'EURUSD');
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Đóng'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _saveTrade() {
    final state = context.read<AppState>();
    final setup = state.setups.isNotEmpty ? state.setups.first : null;
    if (setup == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chưa có setup nào để gán lệnh!')),
      );
      return;
    }

    final checklist = state.checklists.isNotEmpty ? state.checklists.first : null;

    final trade = Trade(
      id: state.newTradeId(),
      setupId: setup.id,
      checklistId: checklist?.id,
      plan: _plan,
      entryTime: DateTime.now(),
      pair: _pair,
      direction: _direction,
      lotSize: double.tryParse(_lotCtrl.text) ?? 0.01,
      entryPrice: double.tryParse(_entryPriceCtrl.text) ?? 0,
      stopLoss: double.tryParse(_slCtrl.text),
      takeProfit: double.tryParse(_tpCtrl.text),
      checklistPassed: true,
      checklistProgress: 0.85,
      vetoTriggered: false,
      notes: _notesCtrl.text,
      status: TradeStatus.pending, // Lệnh mới tạo → CHỜ KHỚP
    );

    state.addTrade(trade);

    // Reset checklist cho lệnh tiếp theo
    for (final c in state.checklists) {
      for (final n in c.nodes) {
        for (final o in n.options) {
          o.selected = false;
        }
      }
      state.updateChecklist(c);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Đã lưu lệnh (chờ khớp)')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Nhập thông tin Lệnh')),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // ==== PLAN (danh sách có thể thêm mới) ====
              DropdownButtonFormField<String>(
                value: state.settings.plans.contains(_plan) && _plan.isNotEmpty ? _plan : null,
                decoration: const InputDecoration(
                  labelText: 'Plan vào lệnh',
                  border: OutlineInputBorder(),
                ),
                items: state.settings.plans.toSet()
                    .map((p) => DropdownMenuItem(
                          value: p,
                          child: Text(p,
                              overflow: TextOverflow.ellipsis, maxLines: 1),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _plan = v ?? ''),
                onSaved: (v) => setState(() => _plan = v ?? ''),
                dropdownColor: Colors.white,
                hint: const Text('Chọn plan...'),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: _managePlans,
                    child: const Text('⚙️ Quản lý Plan'),
                  ),
                  TextButton(
                    onPressed: _managePairs,
                    child: const Text('⚙️ Quản lý Cặp tiền'),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // ==== CẶP TIỀN (danh sách có thể thêm mới) ====
              DropdownButtonFormField<String>(
                value: state.settings.forexPairs.contains(_pair) ? _pair : null,
                decoration: const InputDecoration(
                  labelText: 'Cặp tiền',
                  border: OutlineInputBorder(),
                ),
                items: state.settings.forexPairs.toSet()
                    .map((p) =>
                        DropdownMenuItem(value: p, child: Text(p)))
                    .toList(),
                onChanged: (v) => setState(() => _pair = v ?? 'EURUSD'),
                onSaved: (v) => setState(() => _pair = v ?? 'EURUSD'),
                dropdownColor: Colors.white,
                hint: const Text('Chọn cặp tiền...'),
              ),
              // ==== HƯỚNG ====
              DropdownButtonFormField<String>(
                value: _direction,
                items: const [
                  DropdownMenuItem(value: 'LONG', child: Text('LONG')),
                  DropdownMenuItem(value: 'SHORT', child: Text('SHORT')),
                ],
                onChanged: (v) => setState(() => _direction = v ?? 'LONG'),
                decoration: const InputDecoration(
                  labelText: 'Hướng',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              // ==== GIÁ VÀO LỆNH ====
              TextFormField(
                controller: _entryPriceCtrl,
                decoration: const InputDecoration(labelText: 'Giá vào lệnh'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 16),

              // ==== LOT & SL ====
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _lotCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Lot size'),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _slCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Stop Loss (giá)'),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                  'Ước tính Rủi ro: ${_getCalculatedRiskPips().toStringAsFixed(1)} USD '
                  '(${_getCalculatedRiskPips() > 0 ? _pipDistance.toStringAsFixed(1) : '0'} pip)'),
              const SizedBox(height: 16),

              // ==== TP ====
              TextFormField(
                controller: _tpCtrl,
                decoration: const InputDecoration(labelText: 'Take Profit'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 16),

              // ==== GHICHU ====
              TextFormField(
                controller: _notesCtrl,
                decoration:
                    const InputDecoration(labelText: 'Ghi chú tín hiệu'),
                maxLines: 3,
              ),
              const SizedBox(height: 24),

              ElevatedButton.icon(
                onPressed: _saveTrade,
                icon: const Icon(Icons.save),
                label: const Text('Lưu lệnh (chờ khớp)'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

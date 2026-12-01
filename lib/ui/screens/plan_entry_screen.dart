import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import 'checklist_editor_screen.dart';

/// Tab 1: Chạy checklist trước khi vào lệnh.
class PlanEntryScreen extends StatefulWidget {
  const PlanEntryScreen({super.key});

  @override
  State<PlanEntryScreen> createState() => _PlanEntryScreenState();
}

class _PlanEntryScreenState extends State<PlanEntryScreen> {
  double _progress = 0;
  Checklist? _currentChecklist;

  void _updateProgress(Checklist checklist) {
    final validNodes = checklist.nodes
        .where((n) => n.enabled && n.weight > 0 && !n.isVetoWarning)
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
      if (node.isVetoWarning) {
        if (node.options.any((o) => o.selected)) return true;
      }
    }
    return false;
  }

  void _resetAllChecklist() {
    if (_currentChecklist == null) return;
    final checklist = _currentChecklist!;
    setState(() {
      for (final node in checklist.nodes) {
        for (final opt in node.options) {
          opt.selected = false;
        }
      }
      _progress = 0;
    });
    context.read<AppState>().updateChecklist(checklist);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã reset toàn bộ lựa chọn checklist!')),
    );
  }

  void _proceedToTrade(Checklist checklist) {
    if (_hasVeto(checklist)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🔴 Cảnh báo - Hủy entry!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_progress < 0.8) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Chưa đủ điều kiện (${(_progress * 100).round()}% / 80%)'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✓ Đi đến tab để nhập lệnh (demo)'),
      ),
    );
  }

  void _onOptionSelected(AppState state, String checklistId, String nodeId, String optionId, bool selected) {
    final checklist = state.checklists.firstWhere((c) => c.id == checklistId);
    final node = checklist.nodes.firstWhere((n) => n.id == nodeId);
    
    if (node.exclusive) {
      for (final opt in node.options) {
        opt.selected = (opt.id == optionId);
      }
    } else {
      final opt = node.options.firstWhere((o) => o.id == optionId);
      opt.selected = selected;
    }
    
    setState(() {
      _updateProgress(checklist);
    });
    
    state.updateChecklist(checklist);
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
    _currentChecklist = checklist;
    final threshold = 0.80;
    final vetoActive = _hasVeto(checklist);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checklist'),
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
            tooltip: 'Reset',
            onPressed: _resetAllChecklist,
          ),
        ],
      ),
      body: Column(
        children: [
          // Progress bar nhỏ gọn ở trên cùng
          LinearProgressIndicator(
            value: _progress,
            minHeight: 4,
            backgroundColor: Colors.grey[200],
            color: vetoActive ? Colors.red : (_progress >= threshold ? Colors.green : const Color(0xFF6366F1)),
          ),
          // Header với phần trăm + cảnh báo
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: vetoActive ? Colors.red[50] : Colors.grey[50],
              border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Đã chọn: ${(_progress * 100).round()}%',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: vetoActive ? Colors.red[700] : const Color(0xFF6366F1),
                    fontSize: 16,
                  ),
                ),
                if (vetoActive)
                  Chip(
                    label: Text('🔴 CHẶN LỆNH', style: TextStyle(fontSize: 10, color: Colors.red.shade900)),
                    backgroundColor: Colors.red[100],
                    labelStyle: TextStyle(color: Colors.red.shade900),
                  )
                else if (_progress >= threshold)
                  Chip(
                    label: Text('✓ ĐỦ ĐIỀU KIỆN', style: TextStyle(fontSize: 10, color: Colors.green.shade900)),
                    backgroundColor: Colors.green[100],
                    labelStyle: TextStyle(color: Colors.green.shade900),
                  ),
              ],
            ),
          ),
          // Danh sách điều kiện dạng chip gọn gàng
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: checklist.nodes.where((n) => n.enabled).length,
              itemBuilder: (context, idx) {
                final enabledNodes = checklist.nodes.where((n) => n.enabled).toList();
                final node = enabledNodes[idx];
                final isVeto = node.isVetoWarning;
                
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: isVeto ? Colors.red[50] : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isVeto ? Colors.red[300]! : Colors.grey[200]!),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header của node
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 12,
                              backgroundColor: isVeto ? Colors.red[100] : const Color(0xFF6366F1).withOpacity(0.1),
                              child: Icon(
                                isVeto ? Icons.warning : Icons.fact_check,
                                size: 14,
                                color: isVeto ? Colors.red[700] : const Color(0xFF6366F1),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    node.label,
                                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                  ),
                                  Text(
                                    isVeto ? '⚠️ Cảnh báo' : '${node.weight.round()}%',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isVeto ? Colors.red[600] : Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isVeto)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.red[100],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'BLOCK',
                                  style: TextStyle(color: Colors.red[700], fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Options dạng chip
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: node.options.map((opt) {
                            return ChoiceChip(
                              label: Text(opt.label, style: TextStyle(fontSize: 12)),
                              selected: opt.selected,
                              selectedColor: isVeto ? Colors.red[100] : const Color(0xFF6366F1),
                              labelStyle: TextStyle(
                                color: opt.selected ? (isVeto ? Colors.red[900] : Colors.white) : Colors.grey[700],
                                fontWeight: opt.selected ? FontWeight.bold : FontWeight.normal,
                              ),
                              onSelected: (selected) {
                                _onOptionSelected(state, checklist.id, node.id, opt.id, selected);
                              },
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      // FAB to vào lệnh
      floatingActionButton: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        child: FloatingActionButton.extended(
          onPressed: _progress >= threshold && !vetoActive
              ? () => _proceedToTrade(checklist)
              : null,
          label: Text(vetoActive ? 'HỦY ENTRY' : 'VÀO LỆNH', style: const TextStyle(fontSize: 16)),
          icon: Icon(vetoActive ? Icons.block : Icons.play_arrow),
          backgroundColor: vetoActive ? Colors.red : const Color(0xFF6366F1),
        ),
      ),
    );
  }
}
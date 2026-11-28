import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';

class ChecklistEditorScreen extends StatefulWidget {
  const ChecklistEditorScreen({super.key});

  @override
  State<ChecklistEditorScreen> createState() => _ChecklistEditorScreenState();
}

class _ChecklistEditorScreenState extends State<ChecklistEditorScreen> {
  late Checklist _checklist;

  @override
  void initState() {
    super.initState();
    _checklist = context.read<AppState>().checklists.first;
  }

  void _save() async {
    await context.read<AppState>().updateChecklist(_checklist);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu cấu hình checklist!')),
      );
    }
  }

  void _addNode() {
    final newNode = CheckNode(
      id: 'node-${DateTime.now().millisecondsSinceEpoch}',
      label: 'Điều kiện mới',
      type: NodeType.question,
      weight: 10,
      order: _checklist.nodes.length + 1,
      exclusive: false,
      options: [
        OptionNode(id: 'opt-${DateTime.now().millisecondsSinceEpoch}-1', label: 'Lựa chọn A'),
        OptionNode(id: 'opt-${DateTime.now().millisecondsSinceEpoch}-2', label: 'Lựa chọn B'),
      ],
    );
    setState(() {
      _checklist.nodes.add(newNode);
    });
  }

  void _deleteNode(CheckNode node) {
    setState(() {
      _checklist.nodes.removeWhere((n) => n.id == node.id);
      _updateOrders();
    });
  }

  void _moveNodeUp(int index) {
    if (index > 0) {
      setState(() {
        final node = _checklist.nodes.removeAt(index);
        _checklist.nodes.insert(index - 1, node);
        _updateOrders();
      });
    }
  }

  void _moveNodeDown(int index) {
    if (index < _checklist.nodes.length - 1) {
      setState(() {
        final node = _checklist.nodes.removeAt(index);
        _checklist.nodes.insert(index + 1, node);
        _updateOrders();
      });
    }
  }

  void _moveOptionUp(CheckNode node, int index) {
    if (index > 0) {
      setState(() {
        final opt = node.options.removeAt(index);
        node.options.insert(index - 1, opt);
      });
    }
  }

  void _moveOptionDown(CheckNode node, int index) {
    if (index < node.options.length - 1) {
      setState(() {
        final opt = node.options.removeAt(index);
        node.options.insert(index + 1, opt);
      });
    }
  }

  void _updateOrders() {
    for (int i = 0; i < _checklist.nodes.length; i++) {
      _checklist.nodes[i].order = i + 1;
    }
  }

  void _editNodeSettings(CheckNode node) {
    final labelCtrl = TextEditingController(text: node.label);
    final weightCtrl = TextEditingController(text: '${node.weight}');
    bool isExclusive = node.exclusive;
    NodeType nodeType = node.type;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Cấu hình điều kiện'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: labelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tên điều kiện',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: weightCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Trọng số (%)',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<NodeType>(
                    value: nodeType,
                    decoration: const InputDecoration(
                      labelText: 'Loại điều kiện',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: NodeType.question, child: Text('Câu hỏi / Tiêu chí')),
                      DropdownMenuItem(
                          value: NodeType.option, child: Text('Option (Lựa chọn)')),
                      DropdownMenuItem(
                          value: NodeType.veto, child: Text('🔴 Điều kiện Hủy (VETO)')),
                      DropdownMenuItem(
                          value: NodeType.quantitative, child: Text('Định lượng')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => nodeType = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text('Chế độ lựa chọn:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  RadioListTile<bool>(
                    title: const Text('Chọn NHIỀU phương án (Checkbox)'),
                    subtitle: const Text('Cho phép chọn đồng thời nhiều lựa chọn (VD: FVG + Vùng giá tốt)'),
                    value: false,
                    groupValue: isExclusive,
                    onChanged: (val) => setDialogState(() => isExclusive = val!),
                  ),
                  RadioListTile<bool>(
                    title: const Text('Chỉ chọn MỘT phương án (Radio)'),
                    subtitle: const Text('Độc quyền: chỉ chọn 1 trong số các lựa chọn (VD: Uptrend / Downtrend / Sideway)'),
                    value: true,
                    groupValue: isExclusive,
                    onChanged: (val) => setDialogState(() => isExclusive = val!),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    node.label = labelCtrl.text;
                    node.weight = double.tryParse(weightCtrl.text) ?? 0;
                    node.exclusive = isExclusive;
                  });
                  Navigator.pop(ctx);
                },
                child: const Text('Lưu'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _addOptionToNode(CheckNode node) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thêm lựa chọn mới'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Tên lựa chọn',
            hintText: 'VD: Khung H4 có FVG',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              final label = ctrl.text.trim();
              if (label.isNotEmpty) {
                setState(() {
                  node.options.add(OptionNode(
                    id: 'opt-${DateTime.now().millisecondsSinceEpoch}',
                    label: label,
                  ));
                });
              }
              Navigator.pop(ctx);
            },
            child: const Text('Thêm'),
          ),
        ],
      ),
    );
  }

  void _editOption(CheckNode node, OptionNode option) {
    final ctrl = TextEditingController(text: option.label);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đổi tên lựa chọn'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Tên lựa chọn',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              final label = ctrl.text.trim();
              if (label.isNotEmpty) {
                setState(() {
                  final idx = node.options.indexWhere((o) => o.id == option.id);
                  if (idx != -1) {
                    node.options[idx] = OptionNode(
                      id: option.id,
                      label: label,
                      selected: option.selected,
                      parentQuestionId: option.parentQuestionId,
                    );
                  }
                });
              }
              Navigator.pop(ctx);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  void _deleteOption(CheckNode node, OptionNode option) {
    setState(() {
      node.options.removeWhere((o) => o.id == option.id);
    });
  }

  Widget _buildNodeCard(CheckNode node, int index) {
    final isVeto = node.type == NodeType.veto;
    return Card(
      key: ValueKey(node.id),
      margin: const EdgeInsets.only(bottom: 12),
      elevation: isVeto ? 3 : 1,
      color: isVeto ? Colors.red.shade50 : null,
      child: ExpansionTile(
        initiallyExpanded: true,
        leading: Icon(
          isVeto ? Icons.block : (node.exclusive ? Icons.radio_button_checked : Icons.check_box),
          color: isVeto ? Colors.red : const Color(0xFF6366F1),
        ),
        title: Row(
          children: [
            Icon(Icons.drag_handle, color: const Color(0xFF6366F1), size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                node.label,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Chip(
              label: Text(
                node.exclusive ? 'Chọn 1' : 'Chọn nhiều',
                style: const TextStyle(fontSize: 10),
              ),
              padding: EdgeInsets.zero,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ],
        ),
        subtitle: Text(
          isVeto
              ? 'Điều kiện VETO (Hủy entry khi thỏa mãn)'
              : 'Trọng số: ${node.weight.round()}% • ${node.options.length} lựa chọn',
          style: TextStyle(
            color: isVeto ? Colors.red.shade700 : Colors.grey.shade700,
            fontSize: 12,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, size: 20),
              tooltip: 'Sửa điều kiện',
              onPressed: () => _editNodeSettings(node),
            ),
            IconButton(
              icon: const Icon(Icons.delete, size: 20, color: Colors.red),
              tooltip: 'Xóa điều kiện',
              onPressed: () => _deleteNode(node),
            ),
          ],
        ),
        children: [
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Danh sách lựa chọn:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _addOptionToNode(node),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Thêm lựa chọn'),
                    ),
                  ],
                ),
                if (node.options.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Chưa có lựa chọn nào.',
                      style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
                    ),
                  )
                else
                  ...node.options.asMap().entries.map((entry) {
                    final optIndex = entry.key;
                    final opt = entry.value;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Icon(
                            node.exclusive
                                ? Icons.radio_button_unchecked
                                : Icons.check_box_outline_blank,
                            size: 16,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              opt.label,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          if (optIndex > 0)
                            IconButton(
                              icon: const Icon(Icons.arrow_upward, size: 16),
                              tooltip: 'Lên trên',
                              onPressed: () => _moveOptionUp(node, optIndex),
                            ),
                          if (optIndex < node.options.length - 1)
                            IconButton(
                              icon: const Icon(Icons.arrow_downward, size: 16),
                              tooltip: 'Xuống dưới',
                              onPressed: () => _moveOptionDown(node, optIndex),
                            ),
                          IconButton(
                            icon: const Icon(Icons.edit_note, size: 18),
                            tooltip: 'Sửa tên',
                            onPressed: () => _editOption(node, opt),
                          ),
                          if (node.options.length > 1)
                            IconButton(
                              icon: const Icon(Icons.remove, size: 18, color: Colors.grey),
                              tooltip: 'Xóa',
                              onPressed: () => _deleteOption(node, opt),
                            ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Cài đặt Checklist: ${_checklist.name}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_task),
            tooltip: 'Thêm điều kiện mới',
            onPressed: _addNode,
          ),
          IconButton(
            icon: const Icon(Icons.save),
            tooltip: 'Lưu thay đổi',
            onPressed: _save,
          ),
        ],
      ),
      body: ReorderableListView(
        padding: const EdgeInsets.all(12),
        onReorder: (oldIndex, newIndex) {
          setState(() {
            if (newIndex > oldIndex) {
              newIndex -= 1;
            }
            final node = _checklist.nodes.removeAt(oldIndex);
            _checklist.nodes.insert(newIndex, node);
            _updateOrders();
          });
        },
        children: [
          for (int index = 0; index < _checklist.nodes.length; index++)
            _buildNodeCard(_checklist.nodes[index], index),
        ],
      ),
    );
  }
}

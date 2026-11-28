import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';

class OpenOrdersScreen extends StatefulWidget {
  const OpenOrdersScreen({super.key});

  @override
  State<OpenOrdersScreen> createState() => _OpenOrdersScreenState();
}

class _OpenOrdersScreenState extends State<OpenOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();

    return Column(
      children: [
        TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Chưa khớp'),
            Tab(text: 'Đã khớp'),
            Tab(text: 'Đã đóng'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: const [
              _PendingTradesTab(),
              _FilledTradesTab(),
              _ClosedTradesTab(),
            ],
          ),
        ),
      ],
    );
  }
}

// ============ TAB 1: LỆNH CHƯA KHỚP ============

class _PendingTradesTab extends StatelessWidget {
  const _PendingTradesTab();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pendingTrades =
        state.trades.where((t) => t.status == TradeStatus.pending).toList();

    if (pendingTrades.isEmpty) {
      return const Center(
        child: Text('Không có lệnh đang chờ khớp.',
            textAlign: TextAlign.center),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: pendingTrades.length,
      itemBuilder: (context, index) => _CompactTradeCard(trade: pendingTrades[index]),
    );
  }
}

// ============ CARD GỌN (dùng cho 3 tab) ============

class _CompactTradeCard extends StatelessWidget {
  final Trade trade;
  const _CompactTradeCard({required this.trade});

  String _dateStr(DateTime? dt) {
    if (dt == null) return '-';
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  void _delete(BuildContext context, Trade t) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: Text('Xóa lệnh ${t.pair} ${t.direction}? Không thể khôi phục.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              context.read<AppState>().deleteTrade(t.id);
              Navigator.pop(ctx);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = trade;
    final isLong = t.direction == 'LONG';
    final dirColor = isLong ? Colors.green : Colors.red;

    final isClosed = t.status == TradeStatus.closed;
    final isFilled = t.status == TradeStatus.filled;

    final resultColor = isClosed
        ? (t.winLoss == WinLoss.WIN
            ? Colors.green
            : t.winLoss == WinLoss.LOSS ? Colors.red : Colors.grey)
        : null;
    final resultText = isClosed
        ? (t.winLoss == WinLoss.WIN
            ? 'WIN +\$${t.pnl.abs().toStringAsFixed(0)}'
            : t.winLoss == WinLoss.LOSS
                ? 'LOSS -\$${t.pnl.abs().toStringAsFixed(0)}'
                : 'BE')
        : null;

    // DÒNG 1: cặp + BUY/SELL + plan + lot (trái) | giá V/SL/TP (phải)
    final row1 = Row(
      children: [
        Icon(isLong ? Icons.arrow_upward : Icons.arrow_downward,
            color: dirColor, size: 16),
        const SizedBox(width: 5),
        Text(t.pair,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(width: 5),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
            color: dirColor.withOpacity(0.12),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Text(isLong ? 'BUY' : 'SELL',
              style: TextStyle(
                  fontSize: 10,
                  color: dirColor,
                  fontWeight: FontWeight.bold)),
        ),
        if (t.plan.isNotEmpty) ...[
          const SizedBox(width: 6),
          Text(t.plan,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ],
        const SizedBox(width: 6),
        Text('${t.lotSize} lot',
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const Spacer(),
        Text('V: ${t.entryPrice}', style: const TextStyle(fontSize: 12)),
        if (t.stopLoss != null)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text('SL: ${t.stopLoss}',
                style: const TextStyle(fontSize: 12, color: Colors.redAccent)),
          ),
        if (t.takeProfit != null)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text('TP: ${t.takeProfit}',
                style: const TextStyle(fontSize: 12, color: Colors.green)),
          ),
      ],
    );

    // DÒNG 2: trạng thái/thời gian + kết quả (trái) | nút (phải, cùng hàng)
    final Widget statusInfo;
    if (!isClosed && !isFilled) {
      statusInfo = Row(
        children: [
          const Icon(Icons.schedule, size: 13, color: Colors.grey),
          const SizedBox(width: 3),
          Text('Chờ khớp',
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      );
    } else {
      statusInfo = Row(
        children: [
          const Icon(Icons.access_time, size: 13, color: Colors.grey),
          const SizedBox(width: 3),
          Text('Khớp: ${_dateStr(t.filledTime ?? t.entryTime)}',
              style: const TextStyle(fontSize: 12, color: Colors.grey)),
          if (isClosed) ...[
            const SizedBox(width: 10),
            const Icon(Icons.flag, size: 13, color: Colors.grey),
            const SizedBox(width: 3),
            Text('Đóng: ${_dateStr(t.exitTime)}',
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
          if (resultText != null) ...[
            const SizedBox(width: 10),
            Text(resultText,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: resultColor)),
          ],
        ],
      );
    }

    // Nút hành động nhỏ, đặt cạnh bên phải (cùng hàng với thông tin)
    final Widget actions;
    if (!isClosed && !isFilled) {
      actions = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MiniBtn(
            label: 'Khớp',
            icon: Icons.check,
            color: Colors.green,
            onTapped: () {
              t.checklistPassed = true;
              t.status = TradeStatus.filled;
              t.filledTime = DateTime.now();
              t.updatedAt = DateTime.now();
              context.read<AppState>().updateTrade(t);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Lệnh ${t.pair} đã khớp')),
                );
              }
            },
          ),
          const SizedBox(width: 4),
          _MiniBtn(
            label: 'Không khớp',
            icon: Icons.close,
            color: Colors.red,
            onTapped: () {
              context.read<AppState>().deleteTrade(t.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Đã xóa lệnh ${t.pair} (không khớp)')),
                );
              }
            },
          ),
        ],
      );
    } else if (isFilled) {
      actions = _MiniBtn(
        label: 'Đóng',
        icon: Icons.flag,
        color: Colors.blue,
        onTapped: () => _showCloseDialog(context, t),
      );
    } else {
      actions = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MiniBtn(
            label: 'Sửa',
            icon: Icons.edit,
            color: Colors.orange,
            onTapped: () => _showEditTradeDialog(context, t),
          ),
          const SizedBox(width: 4),
          _MiniBtn(
            label: 'Xóa',
            icon: Icons.delete_outline,
            color: Colors.red,
            onTapped: () => _delete(context, t),
          ),
        ],
      );
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 3),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            row1,
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(child: statusInfo),
                actions,
              ],
            ),
            if (t.notes != null && t.notes!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    const Icon(Icons.note_alt_outlined, size: 13, color: Colors.grey),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text('Lý do đóng: ${t.notes}',
                          style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============ DIALOG ĐÓNG LỆNH ============
  void _showCloseDialog(BuildContext context, Trade t) {
    final exitPriceCtrl =
        TextEditingController(text: t.takeProfit?.toString() ?? '');
    final pnlCtrl = TextEditingController();
    final notesCtrl = TextEditingController(text: t.notes ?? '');
    String winLossResult = 'WIN';
    DateTime closeDate = DateTime.now();

    // Lý do đóng lệnh thường gặp (bấm nhanh để thêm vào ghi chú)
    const quickReasons = [
      'Kéo BE',
      'Tin tức',
      'Chạm SL',
      'Chạm TP',
      'Đóng tay',
      'Trend đảo',
      'Hết phiên',
    ];

    final title = 'Đóng lệnh ${t.pair}';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: exitPriceCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Giá đóng (TP)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: winLossResult,
                  items: const [
                    DropdownMenuItem(value: 'WIN', child: Text('WIN')),
                    DropdownMenuItem(value: 'LOSS', child: Text('LOSS')),
                    DropdownMenuItem(value: 'BE', child: Text('BE')),
                  ],
                  onChanged: (v) => setDialogState(() => winLossResult = v ?? 'WIN'),
                  decoration: const InputDecoration(labelText: 'Kết quả'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: pnlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Lãi/Lỗ (USD)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true, signed: true),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: dialogCtx,
                      initialDate: closeDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null && dialogCtx.mounted) {
                      setDialogState(() => closeDate = picked);
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Ngày đóng lệnh',
                      suffixIcon: Icon(Icons.calendar_today),
                      border: OutlineInputBorder(),
                    ),
                    child: Text(
                        '${closeDate.day.toString().padLeft(2, '0')}/${closeDate.month.toString().padLeft(2, '0')}/${closeDate.year}'),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Lý do đóng lệnh',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: quickReasons.map((reason) {
                    final alreadyIn =
                        notesCtrl.text.contains(reason);
                    return ActionChip(
                      label: Text(reason, style: const TextStyle(fontSize: 12)),
                      backgroundColor: alreadyIn
                          ? Colors.blue[100]
                          : Colors.grey[200],
                      side: BorderSide(
                        color: alreadyIn ? Colors.blue : Colors.grey,
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        setDialogState(() {
                          final current = notesCtrl.text.trim();
                          notesCtrl.text =
                              current.isEmpty ? reason : '$current • $reason';
                        });
                      },
                    );
                  }).toList(),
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
                final pnl = double.tryParse(pnlCtrl.text) ?? 0;
                t.exitPrice = double.tryParse(exitPriceCtrl.text);
                t.winLoss = winLossResult == 'WIN'
                    ? WinLoss.WIN
                    : winLossResult == 'LOSS'
                        ? WinLoss.LOSS
                        : WinLoss.BE;
                t.pnl = pnl;
                t.exitTime = closeDate;
                t.notes = notesCtrl.text.trim().isEmpty
                    ? null
                    : notesCtrl.text.trim();
                t.status = TradeStatus.closed;
                t.updatedAt = DateTime.now();
                context.read<AppState>().updateTrade(t);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(
                            'Đã đóng lệnh ${t.pair} (${t.winLoss.name.toUpperCase()})')),
                  );
                }
              },
              child: const Text('Xác nhận'),
            ),
          ],
        ),
      ),
    );
  }

  // ============ DIALOG SỬA LỆNH ĐÃ ĐÓNG ============
  void _showEditTradeDialog(BuildContext context, Trade t) {
    final pairCtrl = TextEditingController(text: t.pair);
    final directionCtrl = TextEditingController(text: t.direction);
    final lotSizeCtrl = TextEditingController(text: t.lotSize.toStringAsFixed(2));
    final entryPriceCtrl = TextEditingController(text: t.entryPrice.toStringAsFixed(2));
    final stopLossCtrl = TextEditingController(text: t.stopLoss?.toStringAsFixed(2) ?? '');
    final takeProfitCtrl = TextEditingController(text: t.takeProfit?.toStringAsFixed(2) ?? '');
    final planCtrl = TextEditingController(text: t.plan);
    final exitPriceCtrl =
        TextEditingController(text: t.exitPrice?.toString() ?? '');
    final pnlCtrl = TextEditingController(text: t.pnl.toString());
    final notesCtrl = TextEditingController(text: t.notes ?? '');
    String winLossResult = t.winLoss.name; // WIN, LOSS, BE
    DateTime closeDate = t.exitTime ?? DateTime.now();

    const quickReasons = [
      'Kéo BE',
      'Tin tức',
      'Chạm SL',
      'Chạm TP',
      'Đóng tay',
      'Trend đảo',
      'Hết phiên',
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: Text('Sửa lệnh đã đóng: ${t.pair}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Thông tin vào lệnh (trái)
                TextField(
                  controller: pairCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Cặp tiền',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: directionCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Hướng (LONG/SHORT)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: lotSizeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Lot size',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: entryPriceCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Giá vào lệnh',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: stopLossCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Stop Loss',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: takeProfitCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Take Profit',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 4),
                TextField(
                  controller: planCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Plan',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                // Thông tin đóng lệnh (phải)
                TextField(
                  controller: exitPriceCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Giá đóng (TP/Exit)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: winLossResult,
                  items: const [
                    DropdownMenuItem(value: 'WIN', child: Text('WIN')),
                    DropdownMenuItem(value: 'LOSS', child: Text('LOSS')),
                    DropdownMenuItem(value: 'BE', child: Text('BE')),
                  ],
                  onChanged: (v) => setDialogState(() => winLossResult = v ?? 'WIN'),
                  decoration: const InputDecoration(labelText: 'Kết quả'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: pnlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Lãi/Lỗ (USD)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true, signed: true),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: dialogCtx,
                      initialDate: closeDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null && dialogCtx.mounted) {
                      setDialogState(() => closeDate = picked);
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Ngày đóng lệnh',
                      suffixIcon: Icon(Icons.calendar_today),
                      border: OutlineInputBorder(),
                    ),
                    child: Text(
                        '${closeDate.day.toString().padLeft(2, '0')}/${closeDate.month.toString().padLeft(2, '0')}/${closeDate.year}'),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Lý do đóng lệnh',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: quickReasons.map((reason) {
                    final alreadyIn = notesCtrl.text.contains(reason);
                    return ActionChip(
                      label: Text(reason, style: const TextStyle(fontSize: 12)),
                      backgroundColor: alreadyIn
                          ? Colors.blue[100]
                          : Colors.grey[200],
                      side: BorderSide(
                        color: alreadyIn ? Colors.blue : Colors.grey,
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        setDialogState(() {
                          final current = notesCtrl.text.trim();
                          notesCtrl.text =
                              current.isEmpty ? reason : '$current • $reason';
                        });
                      },
                    );
                  }).toList(),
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
                t.pair = pairCtrl.text;
                t.direction = directionCtrl.text;
                t.lotSize = double.tryParse(lotSizeCtrl.text) ?? 0.01;
                t.entryPrice = double.tryParse(entryPriceCtrl.text) ?? 0.0;
                final slText = stopLossCtrl.text.trim();
                t.stopLoss = slText.isEmpty ? null : double.tryParse(slText);
                final tpText = takeProfitCtrl.text.trim();
                t.takeProfit = tpText.isEmpty ? null : double.tryParse(tpText);
                t.plan = planCtrl.text;
                t.exitPrice = double.tryParse(exitPriceCtrl.text);
                t.winLoss = winLossResult == 'WIN'
                    ? WinLoss.WIN
                    : winLossResult == 'LOSS'
                        ? WinLoss.LOSS
                        : WinLoss.BE;
                t.pnl = double.tryParse(pnlCtrl.text) ?? 0;
                t.exitTime = closeDate;
                t.notes = notesCtrl.text.trim().isEmpty
                    ? null
                    : notesCtrl.text.trim();
                t.updatedAt = DateTime.now();
                context.read<AppState>().updateTrade(t);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(
                            'Đã cập nhật lệnh ${t.pair}')),
                  );
                }
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nút hành động nhỏ gọn (icon + chữ, chiều cao tối thiểu)
class _MiniBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTapped;

  const _MiniBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTapped,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTapped,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(label,
                  style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

// ============ TAB 2: LỆNH ĐÃ KHỚP ============

class _FilledTradesTab extends StatelessWidget {
  const _FilledTradesTab();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final filledTrades =
        state.trades.where((t) => t.status == TradeStatus.filled).toList();

    if (filledTrades.isEmpty) {
      return const Center(
        child: Text('Không có lệnh đang chạy.', textAlign: TextAlign.center),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: filledTrades.length,
      itemBuilder: (context, index) => _CompactTradeCard(trade: filledTrades[index]),
    );
  }
}

// ============ TAB 3: LỆNH ĐÃ ĐÓNG (có bộ lọc) ============

class _ClosedTradesTab extends StatefulWidget {
  const _ClosedTradesTab();

  @override
  State<_ClosedTradesTab> createState() => _ClosedTradesTabState();
}

class _ClosedTradesTabState extends State<_ClosedTradesTab> {
  DateTime? _selectedDate;
  bool _showWeekly = false;
  bool _showMonthly = false;

  List<Trade> _applyFilter(List<Trade> trades) {
    if (_showWeekly) {
      final now = DateTime.now();
      final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
      final endOfWeek = startOfWeek.add(const Duration(days: 7));
      return trades.where((t) =>
              t.exitTime != null &&
              t.exitTime!.isAfter(startOfWeek) &&
              t.exitTime!.isBefore(endOfWeek))
          .toList();
    }
    if (_showMonthly) {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final endOfMonth = DateTime(now.year, now.month + 1, 1);
      return trades.where((t) =>
              t.exitTime != null &&
              t.exitTime!.isAfter(startOfMonth) &&
              t.exitTime!.isBefore(endOfMonth))
          .toList();
    }
    if (_selectedDate != null) {
      final start = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day);
      final end = DateTime(start.year, start.month, start.day + 1);
      return trades.where((t) =>
              t.exitTime != null &&
              t.exitTime!.isAfter(start) &&
              t.exitTime!.isBefore(end))
          .toList();
    }
    return trades;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bộ lọc lệnh đã đóng'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Theo ngày'),
              trailing: _selectedDate != null
                  ? Text(
                      '${_selectedDate!.day.toString().padLeft(2, '0')}/${_selectedDate!.month.toString().padLeft(2, '0')}/${_selectedDate!.year}',
                      style: const TextStyle(fontSize: 13))
                  : const Text('Tất cả', style: TextStyle(fontSize: 13)),
              onTap: () {
                _pickDate();
                Navigator.pop(ctx);
              },
            ),
            SwitchListTile.adaptive(
              value: _showWeekly,
              title: const Text('Tuần này'),
              onChanged: (v) => setState(() {
                _showWeekly = v;
                if (v) {
                  _selectedDate = null;
                  _showMonthly = false;
                }
              }),
            ),
            SwitchListTile.adaptive(
              value: _showMonthly,
              title: const Text('Tháng này'),
              onChanged: (v) => setState(() {
                _showMonthly = v;
                if (v) {
                  _selectedDate = null;
                  _showWeekly = false;
                }
              }),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _selectedDate = null;
                _showWeekly = false;
                _showMonthly = false;
              });
              Navigator.pop(ctx);
            },
            child: const Text('Xóa bộ lọc'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    var closedTrades =
        state.trades.where((t) => t.status == TradeStatus.closed).toList();
    closedTrades = _applyFilter(closedTrades);
    closedTrades.sort((a, b) => b.exitTime!.compareTo(a.exitTime!));

    final hasFilter = _selectedDate != null || _showWeekly || _showMonthly;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              if (hasFilter) ...[
                if (_selectedDate != null)
                  _FilterChip(
                    label:
                        'Ngày ${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                    onDeleted: () => setState(() => _selectedDate = null),
                  ),
                if (_showWeekly)
                  _FilterChip(
                      label: 'Tuần này',
                      onDeleted: () => setState(() => _showWeekly = false)),
                if (_showMonthly)
                  _FilterChip(
                      label: 'Tháng này',
                      onDeleted: () => setState(() => _showMonthly = false)),
                const SizedBox(width: 6),
              ],
              IconButton(
                icon: const Icon(Icons.filter_list, size: 22),
                tooltip: 'Bộ lọc',
                onPressed: _showFilterDialog,
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text('Tổng: ${closedTrades.length} lệnh',
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ),
              ),
            ],
          ),
        ),
        if (closedTrades.isEmpty)
          const Expanded(
            child: Center(
              child: Text('Không có lệnh đã đóng.',
                  textAlign: TextAlign.center),
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: closedTrades.length,
              itemBuilder: (context, index) =>
                  _CompactTradeCard(trade: closedTrades[index]),
            ),
          ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final VoidCallback onDeleted;
  const _FilterChip({required this.label, required this.onDeleted});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4.0),
      child: Chip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        deleteIcon: const Icon(Icons.close, size: 16),
        onDeleted: onDeleted,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

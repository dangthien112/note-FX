import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';

class JournalScreen extends StatelessWidget {
  const JournalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final trades = state.trades
        .where((t) => t.exitTime != null && t.winLoss != WinLoss.BE)
        .toList();

    if (trades.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.arrow_downward, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('Chưa có lệnh nào đã đóng. Ghi lệnh vào để bắt đầu journal.'),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: trades.length,
      itemBuilder: (context, index) {
        final t = trades[index];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: t.winLoss == WinLoss.WIN ? Colors.green[100] : Colors.red[100],
            child: Icon(
              t.direction == 'LONG' ? Icons.trending_up : Icons.trending_down,
              color: t.winLoss == WinLoss.WIN ? Colors.green : Colors.red,
            ),
          ),
          title: Text('${t.pair} ${t.direction}'),
          subtitle: Text(
            'Checklist ${(t.checklistProgress * 100).round()}% - ${t.checklistPassed ? 'ĐÚNG' : 'SAI'} - ${t.winLoss.name}',
            style: TextStyle(color: t.winLoss == WinLoss.WIN ? Colors.green : Colors.red),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${t.pnl.toStringAsFixed(1)} pips'),
              const Text(' Lợi nhuận', style: TextStyle(fontSize: 12)),
            ],
          ),
          onTap: () => _showTradeDetails(context, t),
        );
      },
    );
  }

  void _showTradeDetails(BuildContext context, Trade t) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Chi tiết lệnh ${t.pair} ${t.direction}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _detail('Giá vào', t.entryPrice.toString()),
            _detail('Giá đóng', t.exitPrice?.toString() ?? '-'),
            _detail('Stop Loss', t.stopLoss?.toString() ?? '-'),
            _detail('Take Profit', t.takeProfit?.toString() ?? '-'),
            _detail('Lot Size', t.lotSize.toString()),
            _detail('Checklist', '${(t.checklistProgress * 100).round()}%'),
            _detail('Veto', t.vetoTriggered ? 'CÓ' : 'KHÔNG'),
            _detail('Ghi chú', t.notes ?? ''),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, String val) =>
    Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('$label:', style: TextStyle(color: Colors.grey)),
        Text(val, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    ));
}
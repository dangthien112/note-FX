import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';

class SetupsScreen extends StatelessWidget {
  const SetupsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final setups = state.activeSetups;

    if (setups.isEmpty) {
      return const Center(
        child: Text('Chưa có setup nào. Hãy tạo setup mới để bắt đầu trading.'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(8),
      itemCount: setups.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final s = setups[index];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.blue[100],
            child: Text(s.name[0].toUpperCase()),
          ),
          title: Text(s.name),
          subtitle: Text('${s.currencyPair} | ${s.timeframe} | ${s.bias}'),
          trailing: _buildWinRateBadge(context, s),
          onTap: () => _showSetupDetails(context, s),
        );
      },
    );
  }

  Widget _buildWinRateBadge(BuildContext context, Setup s) {
    final allTrades = context.watch<AppState>().trades
        .where((t) => t.setupId == s.id && t.exitTime != null)
        .toList();

    final total = allTrades.length;
    final wins =
        allTrades.where((t) => t.winLoss == WinLoss.WIN).length;
    final winRate = total > 0 ? wins / total : 0.5;

    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: winRate >= 0.6
            ? Colors.green[100]
            : (winRate < 0.4 ? Colors.red[100] : Colors.orange[100]),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${(winRate * 100).toStringAsFixed(0)}%',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color:
                  winRate >= 0.6 ? Colors.green[700] : (winRate < 0.4 ? Colors.red[700] : Colors.orange[700]),
            ),
          ),
          Text(
            '$wins/$total',
            style: const TextStyle(fontSize: 10, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  void _showSetupDetails(BuildContext context, Setup s) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(s.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detail('Mô tả', s.description),
            _detail('Cặp tiền', s.currencyPair ?? 'N/A'),
            _detail('Timeframe', s.timeframe ?? 'N/A'),
            _detail('Hướng', s.bias ?? 'N/A'),
            if (s.checklistId != null) _detail('Checklist', s.checklistId!),
            _detail('Min/Max lệnh', '${s.minTrades} - ${s.maxTrades}'),
            _detail('Threshold win%', '${s.winRateThreshold}%'),
            _detail('Auto disable?', s.autoDisableOnLowWinRate ? 'CÓ' : 'KHÔNG'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _createNewSetup(context);
            },
            child: const Text('Tạo mới'),
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, String val) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('$label:', style: const TextStyle(color: Colors.grey)),
            Text(val, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      );

  void _createNewSetup(BuildContext context) {
    final name = 'New Setup';
    final s = Setup(
      id: context.read<AppState>().newTradeId(),
      name: name,
    );
    context.read<AppState>().addSetup(s);
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Setup $name đã được tạo. Hãy điền chi tiết.')),
    );
  }
}
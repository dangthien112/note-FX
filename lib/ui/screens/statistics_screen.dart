import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  void _showEditCapitalDialog(BuildContext context, AppState state) {
    final ctrl =
        TextEditingController(text: state.settings.capital.toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cài đặt vốn ban đầu'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Vốn ban đầu (USD)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              final val = double.tryParse(ctrl.text);
              if (val != null && val >= 0) {
                final newSettings = state.settings;
                newSettings.capital = val;
                state.saveSettings(newSettings);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  int _isoWeek(DateTime d) {
    final date = DateTime(d.year, d.month, d.day);
    final weekday = (date.weekday + 1) % 7;
    final thursday = date.subtract(Duration(days: weekday - 4));
    final year = thursday.year;
    final jan1 = DateTime(year, 1, 1);
    return ((thursday.difference(jan1).inDays - (thursday.weekday - 1)) ~/ 7) +
        1;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    final closedTrades =
        state.trades.where((t) => t.status == TradeStatus.closed).toList();
    final total = closedTrades.length;

    final capital = state.settings.capital;
    final totalPnl = closedTrades.fold(0.0, (sum, t) => sum + t.pnl);
    final equity = capital + totalPnl;
    final totalPnlPct = capital > 0 ? totalPnl / capital * 100 : 0.0;

    String fmtUsd(double v) =>
        '${v >= 0 ? "+" : "-"}\$${v.abs().toStringAsFixed(2)}';
    String fmtPct(double v) =>
        '${v >= 0 ? "+" : "-"}${v.abs().toStringAsFixed(1)}%';
    Color pnlColor(double v) =>
        v > 0 ? Colors.green : (v < 0 ? Colors.red : Colors.grey);

    final wins = closedTrades.where((t) => t.winLoss == WinLoss.WIN).length;
    final losses =
        closedTrades.where((t) => t.winLoss == WinLoss.LOSS).length;
    final winLosses = wins + losses;
    final winRate = winLosses > 0 ? wins / winLosses : 0.0;

    // Tuần
    final weeklyMap = <String, double>{};
    final weeklyCount = <String, int>{};
    for (final t in closedTrades) {
      if (t.exitTime == null) continue;
      final d = t.exitTime!;
      final key = 'W${_isoWeek(d)}/${d.year}';
      weeklyMap[key] = (weeklyMap[key] ?? 0) + t.pnl;
      weeklyCount[key] = (weeklyCount[key] ?? 0) + 1;
    }
    final weeklyEntries = weeklyMap.entries.toList()
      ..sort((a, b) => _weekNum(b.key).compareTo(_weekNum(a.key)));

    // Tháng
    final monthlyMap = <String, double>{};
    final monthlyCount = <String, int>{};
    for (final t in closedTrades) {
      if (t.exitTime == null) continue;
      final d = t.exitTime!;
      final key = '${d.month.toString().padLeft(2, '0')}/${d.year}';
      monthlyMap[key] = (monthlyMap[key] ?? 0) + t.pnl;
      monthlyCount[key] = (monthlyCount[key] ?? 0) + 1;
    }
    final monthlyEntries = monthlyMap.entries.toList()
      ..sort((a, b) => _monthNum(b.key).compareTo(_monthNum(a.key)));

    // Kỳ gần nhất (dùng cho ô tổng quan)
    final latestWeek = weeklyEntries.isNotEmpty ? weeklyEntries.first : null;
    final latestMonth =
        monthlyEntries.isNotEmpty ? monthlyEntries.first : null;
    final weekTrades =
        latestWeek != null ? (weeklyCount[latestWeek.key] ?? 0) : 0;
    final monthTrades =
        latestMonth != null ? (monthlyCount[latestMonth.key] ?? 0) : 0;

    final planStats = _groupStats(
        closedTrades, (t) => t.plan.isEmpty ? '(không có plan)' : t.plan);
    final pairStats = _groupStats(closedTrades, (t) => t.pair);

    if (total == 0) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Chưa có lệnh đã đóng nào.\nThống kê sẽ hiển thị sau khi bạn đóng lệnh.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    final cardBg = theme.cardColor;
    final nowText = theme.textTheme.bodySmall!.color!;

    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        // ==== HẢI 1: TÀI KHOẢN — 2 Ô ĐẲNG BẰNG ===
        Row(
          children: [
            Expanded(
              child: _InfoCard(
                title: 'Tổng tài khoản',
                value: '\$${equity.toStringAsFixed(0)}',
                accent: equity >= capital ? Colors.green : Colors.red,
                bg: cardBg,
                border: Color.fromARGB(30, 0, 0, 0),
                text: nowText,
                onEdit: () => _showEditCapitalDialog(context, state),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _InfoCard(
                title: 'Tổng P&L',
                value: '${fmtUsd(totalPnl)} (${fmtPct(totalPnlPct)})',
                accent: pnlColor(totalPnl),
                bg: cardBg,
                border: Color.fromARGB(30, 0, 0, 0),
                text: nowText,
                subtitle: 'Tuần ${fmtUsd(latestWeek?.value ?? 0)} • Tháng ${fmtUsd(latestMonth?.value ?? 0)}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // ==== HẢI 2: LỆNH — 2 Ô ĐẲNG BẰNG ===
        Row(
          children: [
            Expanded(
              child: _InfoCard(
                title: 'Tổng lệnh',
                value: '$total lệnh',
                accent: Colors.blue,
                bg: cardBg,
                border: Color.fromARGB(30, 0, 0, 0),
                text: nowText,
                subtitle: 'Tuần $weekTrades • Tháng $monthTrades (BE: ${closedTrades.where((t) => t.winLoss == WinLoss.BE).length})',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _InfoCard(
                title: 'Win Rate',
                value: '${(winRate * 100).toStringAsFixed(0)}%',
                accent: Colors.orange,
                bg: cardBg,
                border: Color.fromARGB(30, 0, 0, 0),
                text: nowText,
                subtitle: 'Win $wins • Loss $losses',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // ==== HẢI 3: WIN RATE THEO PLAN & CẶP TIỀN ===
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Chi tiết Win Rate',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                _sectionHeader('Theo Plan', Colors.deepPurple),
                if (planStats.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text('Chưa có dữ liệu plan',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                  )
                else
                  ...planStats.map((s) => _GroupBarTile(stat: s)),
                const SizedBox(height: 4),
                _sectionHeader('Theo Cặp tiền', Colors.teal),
                if (pairStats.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text('Chưa có dữ liệu cặp tiền',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                  )
                else
                  ...pairStats.map((s) => _GroupBarTile(stat: s)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 14,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 6),
          Text(title,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: color)),
        ],
      ),
    );
  }

  int _weekNum(String key) {
    final parts = key.split('/');
    final week = int.parse(parts[0].replaceAll('W', ''));
    return int.parse(parts[1]) * 100 + week;
  }

  int _monthNum(String key) {
    final parts = key.split('/');
    return int.parse(parts[1]) * 100 + int.parse(parts[0]);
  }

  List<_GroupStat> _groupStats(
      List<Trade> trades, String Function(Trade) keyOf) {
    final map = <String, List<Trade>>{};
    for (final t in trades) {
      map.putIfAbsent(keyOf(t), () => []).add(t);
    }
    return map.entries
        .map((e) => _GroupStat(name: e.key, trades: e.value))
        .toList()
      ..sort((a, b) => b.pnl.compareTo(a.pnl));
  }
}

class _GroupStat {
  final String name;
  final List<Trade> trades;
  const _GroupStat({required this.name, required this.trades});

  int get total => trades.length;
  int get wins => trades.where((t) => t.winLoss == WinLoss.WIN).length;
  int get losses => trades.where((t) => t.winLoss == WinLoss.LOSS).length;
  double get pnl => trades.fold(0.0, (s, t) => s + t.pnl).toDouble();
  double get winRate {
    final wl = wins + losses;
    return wl > 0 ? wins / wl : 0;
  }
}

/// Ô thông tin nhỏ gọn (dùng cho phần tổng quan 2 cột)
class _InfoCard extends StatelessWidget {
  final String title;
  final String value;
  final Color accent;
  final Color bg;
  final Color border;
  final Color text;
  final VoidCallback? onEdit;
  final String? subtitle;

  const _InfoCard({
    required this.title,
    required this.value,
    required this.accent,
    required this.bg,
    required this.border,
    required this.text,
    this.onEdit,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color.fromARGB(10, 0, 0, 0),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                    title,
                    style: const TextStyle(
                        fontSize: 14, color: Colors.grey, height: 1.4)),
              ),
              if (onEdit != null)
                IconButton(
                  icon: Icon(Icons.edit, size: 16, color: accent),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: onEdit,
                  tooltip: 'Sửa vốn ban đầu',
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold, color: accent)),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle!,
                style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ],
      ),
    );
  }
}

/// Thanh tiến trình cho một nhóm (Plan hay Cặp tiền)
class _GroupBarTile extends StatelessWidget {
  final _GroupStat stat;
  const _GroupBarTile({required this.stat});

  @override
  Widget build(BuildContext context) {
    final wl = stat.wins + stat.losses;
    final winPct = wl > 0 ? stat.wins / wl * 100 : 0.0;
    final lossPct = wl > 0 ? stat.losses / wl * 100 : 0.0;
    final barColor = winPct >= 50 ? Colors.green : Colors.orange;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(stat.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 13)),
              Text('$wl lệnh',
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 3),
          // Thanh thắng/thua
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: wl > 0 ? stat.wins / wl : 0,
              minHeight: 6,
              backgroundColor: Colors.red.withOpacity(0.25),
              valueColor: AlwaysStoppedAnimation(barColor.withOpacity(0.7)),
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Win ${winPct.toStringAsFixed(0)}% • Loss ${lossPct.toStringAsFixed(0)}%',
                  style: TextStyle(fontSize: 11, color: barColor)),
              Text('${stat.wins}W / ${stat.losses}L / ${stat.total - stat.wins - stat.losses}BE (Tổng ${stat.total})',
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../state/app_state.dart';
import 'plan_entry_screen.dart';
import 'open_orders_screen.dart';
import 'statistics_screen.dart';
import 'sync_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final openCount = state.trades
        .where((t) => t.exitTime == null)
        .length;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Note FX'),
          actions: [
            IconButton(
              icon: const Icon(Icons.sync),
              tooltip: 'Đồng bộ & Xuất Excel',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SyncScreen()),
              ),
            ),
          ],
          bottom: TabBar(
            tabs: [
              const Tab(
                icon: Icon(Icons.checklist),
                text: 'Checklist & Vào lệnh',
              ),
              Tab(
                icon: const Icon(Icons.list_alt),
                child: openCount > 0 ? Text('Danh sách lệnh ($openCount)') : const Text('Danh sách lệnh'),
              ),
              const Tab(
                icon: Icon(Icons.bar_chart),
                text: 'Thống kê',
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            PlanEntryScreen(),
            OpenOrdersScreen(),
            StatisticsScreen(),
          ],
        ),
      ),
    );
  }
}

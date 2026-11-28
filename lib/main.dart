import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'state/app_state.dart';
import 'ui/screens/home_screen.dart';

void main() {
  runApp(const NoteFXApp());
}

class NoteFXApp extends StatelessWidget {
  const NoteFXApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState()..init(),
      child: MaterialApp(
        title: 'Note FX — Trading Journal',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF6366F1),
          ),
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF5F6FA),
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
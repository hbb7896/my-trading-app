import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'auth_gate.dart';
import 'trading_master.dart';

void main() => runApp(const TradingMasterApp());

class TradingMasterApp extends StatelessWidget {
  const TradingMasterApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Trading Master',
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    home: const bool.fromEnvironment('MASTER_PREVIEW')
        ? const TradingMasterScreen(preview: true)
        : AuthGate(
            child: (api) => TradingMasterScreen(
              key: ValueKey(api?.baseUrl ?? 'local'),
              api: api,
            ),
          ),
  );
}

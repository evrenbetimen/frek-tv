/// Kök widget: tema + durum sağlayıcı.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'state/app_state.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

class FrekTvApp extends StatelessWidget {
  const FrekTvApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>.value(
      value: state,
      child: Consumer<AppState>(
        builder: (context, value, _) => MaterialApp(
          title: 'Frek TV',
          debugShowCheckedModeBanner: false,
          theme: buildTvTheme(value.settings),
          home: const Shell(),
        ),
      ),
    );
  }
}

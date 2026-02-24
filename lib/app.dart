import 'package:flutter/material.dart';
import 'config/theme.dart';
import 'config/router.dart';

class DebtCrusherApp extends StatelessWidget {
  const DebtCrusherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'DebtCrusher',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: appRouter,
    );
  }
}

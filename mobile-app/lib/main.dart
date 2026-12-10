import 'package:flutter/material.dart';
import 'screens/role_select_screen.dart';
import 'services/api_service.dart';
import 'theme/app_theme.dart';

void main() => runApp(AlIctApp(api: ApiService()));

class AlIctApp extends StatelessWidget {
  const AlIctApp({super.key, required this.api});

  final ApiService api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ICTify',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: RoleSelectScreen(api: api),
    );
  }
}

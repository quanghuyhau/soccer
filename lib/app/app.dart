import 'package:flutter/material.dart';

import '../core/designsystem/app_theme.dart';
import '../features/match_schedule/presentation/pages/match_list_page.dart';

class SoccerApp extends StatelessWidget {
  const SoccerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Soccer',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const MatchListPage(),
    );
  }
}

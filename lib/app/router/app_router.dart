import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/live_gold_sliver/presentation/screen/gold_silver_screen.dart';
import '../../features/live_ticker/presentation/pages/live_ticker_page.dart';
import '../../features/match_schedule/domain/entities/match_entity.dart';
import '../../features/match_schedule/presentation/pages/match_detail_page.dart';
import '../../features/match_schedule/presentation/pages/match_list_page.dart';
import 'app_routes.dart';

/// Root navigator key used by `GoRouter` and global dialogs (maintenance,
/// force update, session expired).
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// Single source of truth for app navigation and transitions.
class AppRouter {
  const AppRouter._();

  static final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.homePath,
    routes: [
      GoRoute(
        path: AppRoutes.homePath,
        name: AppRoutes.homeName,
        builder: (context, state) => const MatchListPage(),
      ),
      GoRoute(
        path: AppRoutes.matchDetailPath,
        name: AppRoutes.matchDetailName,
        builder: (context, state) {
          final match = state.extra as MatchEntity?;
          final matchId = state.pathParameters['id'] ?? '';
          return MatchDetailPage(matchId: matchId, match: match);
        },
      ),
      GoRoute(
        path: AppRoutes.liveTickerPath,
        name: AppRoutes.liveTickerName,
        builder: (context, state) => const LiveTickerPage(),
      ),
      GoRoute(
        path: AppRoutes.goldSilverPath,
        name: AppRoutes.goldSilverName,
        builder: (context, state) => const GoldSilverScreen(),
      ),
    ],
  );
}

/// Clean navigation helper so screens call typed methods instead of raw paths.
class AppNavigator {
  const AppNavigator._();

  static void toHome(BuildContext context) {
    context.goNamed(AppRoutes.homeName);
  }

  static Future<void> toMatchDetail(BuildContext context, MatchEntity match) {
    return context.pushNamed(
      AppRoutes.matchDetailName,
      pathParameters: {'id': match.id},
      extra: match,
    );
  }

  static Future<void> toLiveTicker(BuildContext context) {
    return context.pushNamed(AppRoutes.liveTickerName);
  }

  static Future<void> toGoldSilver(BuildContext context) {
    return context.pushNamed(AppRoutes.goldSilverName);
  }

  static void pop<T>(BuildContext context, [T? result]) {
    if (context.canPop()) {
      context.pop(result);
    }
  }


}

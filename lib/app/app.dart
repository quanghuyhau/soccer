import 'dart:async';

import 'package:flutter/material.dart';

import '../core/common/global_error_bus.dart';
import '../core/designsystem/app_theme.dart';
import '../core/di/injection.dart';
import '../core/domain/data_resetter.dart';
import 'router/app_router.dart';

class SoccerApp extends StatefulWidget {
  const SoccerApp({super.key});

  @override
  State<SoccerApp> createState() => _SoccerAppState();
}

class _SoccerAppState extends State<SoccerApp> {
  StreamSubscription<GlobalErrorEvent>? _globalErrorSub;
  bool _isDialogShowing = false;

  @override
  void initState() {
    super.initState();
    _globalErrorSub = sl<GlobalErrorBus>().events.listen(_handleGlobalError);
  }

  @override
  void dispose() {
    _globalErrorSub?.cancel();
    super.dispose();
  }

  Future<void> _handleGlobalError(GlobalErrorEvent event) async {
    final navContext = rootNavigatorKey.currentContext;
    if (navContext == null || _isDialogShowing) return;

    _isDialogShowing = true;
    try {
      if (event is SessionExpiredGlobalEvent) {
        await sl<AppDataResetCoordinator>().resetAll();
      }
      if (!navContext.mounted) return;

      final (title, message) = switch (event) {
        SessionExpiredGlobalEvent() => (
            'Phiên đăng nhập hết hạn',
            'Vui lòng đăng nhập lại để tiếp tục.',
          ),
        MaintenanceGlobalEvent() => (
            'Hệ thống đang bảo trì',
            'Dịch vụ đang được nâng cấp. Vui lòng quay lại sau ít phút.',
          ),
        ForceUpdateGlobalEvent() => (
            'Cập nhật ứng dụng',
            'Đã có phiên bản mới. Vui lòng cập nhật để tiếp tục sử dụng.',
          ),
      };

      await showDialog<void>(
        context: navContext,
        barrierDismissible: event is! ForceUpdateGlobalEvent,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Đã hiểu'),
            ),
          ],
        ),
      );
    } finally {
      _isDialogShowing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Soccer',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      routerConfig: AppRouter.router,
    );
  }
}

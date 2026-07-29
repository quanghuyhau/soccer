import 'package:flutter/material.dart';

import 'package:soccer/di/di.dart';
import 'package:soccer/helpers/notification_registration_service.dart';
import 'package:soccer/presentation/application/auth_gate.dart';
import 'package:soccer/presentation/common/widgets/app_design.dart';
import 'package:soccer/presentation/common/widgets/base_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await Future.wait([
      getIt<NotificationRegistrationService>()
          .registerCurrentDeviceOnAppStart(),
      Future<void>.delayed(const Duration(milliseconds: 900)),
    ]);

    if (!mounted) {
      return;
    }

    setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) {
      return const AuthGate();
    }

    return BaseScreen(
      padding: EdgeInsets.zero,
      useSafeArea: false,
      background: const BasePitchBackground(compact: true),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.sports_soccer,
                size: 42,
                color: AppColors.teal,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Soccer Booking',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Đang khởi tạo ứng dụng',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.6,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

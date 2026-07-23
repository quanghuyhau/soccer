import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:soccer/di/di.dart';
import 'package:soccer/presentation/common/widgets/app_button.dart';
import 'package:soccer/presentation/common/widgets/app_design.dart';
import 'package:soccer/presentation/common/widgets/base_popup.dart';
import 'package:soccer/presentation/screens/soft_otp/cubit/soft_otp_cubit.dart';
import 'package:soccer/presentation/screens/soft_otp/state/soft_otp_state.dart';

Future<bool?> showSoftOtpDialog({
  required BuildContext context,
  required String purpose,
  String transactionId = 'TEST',
  String title = 'Kích hoạt Soft OTP',
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) {
      return BlocProvider(
        create: (_) =>
            getIt<SoftOtpCubit>()
              ..activateDevice(purpose: purpose, transactionId: transactionId),
        child: _SoftOtpActivationDialog(title: title),
      );
    },
  );
}

class SoftOtpCodeResult {
  const SoftOtpCodeResult({
    required this.deviceId,
    required this.otpCode,
    required this.purpose,
    required this.transactionId,
  });

  final String deviceId;
  final String otpCode;
  final String purpose;
  final String transactionId;
}

Future<SoftOtpCodeResult?> showSoftOtpCodeDialog({
  required BuildContext context,
  required String purpose,
  required String transactionId,
  String title = 'Xác nhận giao dịch',
}) {
  return showDialog<SoftOtpCodeResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) {
      return BlocProvider(
        create: (_) => getIt<SoftOtpCubit>()
          ..prepareTransactionOtp(
            purpose: purpose,
            transactionId: transactionId,
          ),
        child: _SoftOtpTransactionDialog(title: title),
      );
    },
  );
}

class _SoftOtpActivationDialog extends StatelessWidget {
  const _SoftOtpActivationDialog({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SoftOtpCubit, SoftOtpState>(
      listenWhen: (previous, current) {
        return previous.failure != current.failure ||
            previous.isActivated != current.isActivated;
      },
      listener: (context, state) {
        final failure = state.failure;
        if (failure != null) {
          BasePopup.showFailure(failure, context: context);
        }

        if (state.isActivated) {
          Navigator.of(context).pop(true);
          BasePopup.showSuccess('Kích hoạt Soft OTP thành công');
        }
      },
      builder: (context, state) {
        return _SoftOtpShell(
          title: title,
          isLoading: state.isLoading,
          onClose: () => Navigator.of(context).pop(false),
          children: [
            Text(
              state.isActivated
                  ? 'Thiết bị này đã sẵn sàng tự tạo mã xác thực.'
                  : 'App đang nhận secret một lần từ backend và lưu an toàn trên thiết bị.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.muted,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            _InfoRow(
              icon: Icons.vpn_key_outlined,
              text: state.isActivated
                  ? 'Secret đã được lưu trong secure storage.'
                  : 'Secret không gửi lại ở các giao dịch sau.',
            ),
            const SizedBox(height: 18),
            AppButton.primary(
              label: state.isLoading ? 'Đang kích hoạt' : 'Đã hiểu',
              icon: const Icon(Icons.check),
              isExpanded: true,
              isLoading: state.isLoading,
              onPressed: state.isLoading
                  ? null
                  : () => Navigator.of(context).pop(state.isActivated),
            ),
          ],
        );
      },
    );
  }
}

class _SoftOtpTransactionDialog extends StatelessWidget {
  const _SoftOtpTransactionDialog({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SoftOtpCubit, SoftOtpState>(
      listenWhen: (previous, current) => previous.failure != current.failure,
      listener: (context, state) {
        final failure = state.failure;
        if (failure != null) {
          BasePopup.showFailure(failure, context: context);
        }
      },
      builder: (context, state) {
        final cubit = context.read<SoftOtpCubit>();
        final code = state.generatedCode;

        return _SoftOtpShell(
          title: title,
          isLoading: state.isLoading,
          onClose: () => Navigator.of(context).pop(),
          children: [
            Text(
              'App đã sinh mã OTP từ secret trong máy. Nhập lại mã bên dưới để xác nhận giao dịch.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.muted,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            _InfoRow(
              icon: Icons.receipt_long_outlined,
              text: 'Giao dịch: ${state.transactionId}',
            ),
            const SizedBox(height: 10),
            _InfoRow(
              icon: Icons.timer_outlined,
              text: 'Mã hợp lệ theo time-window 30 giây.',
            ),
            const SizedBox(height: 14),
            _OtpCodeBox(code: code?.otp),
            const SizedBox(height: 14),
            TextField(
              controller: cubit.otpController,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              maxLength: 6,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: const InputDecoration(
                counterText: '',
                labelText: 'Nhập mã OTP',
                prefixIcon: Icon(Icons.pin_outlined),
              ),
            ),
            const SizedBox(height: 18),
            AppButton.primary(
              label: state.isLoading ? 'Đang tạo mã' : 'Xác nhận',
              icon: const Icon(Icons.arrow_forward),
              isExpanded: true,
              isLoading: state.isLoading,
              onPressed: state.isLoading || code == null
                  ? null
                  : () {
                      final input = cubit.otpController.text.trim();
                      if (input.length != 6) {
                        BasePopup.showError(
                          'Mã OTP gồm 6 số',
                          context: context,
                        );
                        return;
                      }

                      if (input != code.otp) {
                        BasePopup.showError(
                          'Mã OTP không khớp',
                          context: context,
                        );
                        return;
                      }

                      Navigator.of(context).pop(
                        SoftOtpCodeResult(
                          deviceId: code.deviceId,
                          otpCode: input,
                          purpose: code.purpose,
                          transactionId: code.transactionId,
                        ),
                      );
                    },
            ),
            const SizedBox(height: 8),
            AppButton.text(
              label: 'Tạo lại mã',
              isExpanded: true,
              isLoading: state.isLoading,
              onPressed: state.isLoading
                  ? null
                  : () {
                      cubit.otpController.clear();
                      cubit.generateTransactionOtp(
                        purpose: state.purpose,
                        transactionId: state.transactionId,
                      );
                    },
            ),
          ],
        );
      },
    );
  }
}

class _SoftOtpShell extends StatelessWidget {
  const _SoftOtpShell({
    required this.title,
    required this.children,
    required this.isLoading,
    required this.onClose,
  });

  final String title;
  final List<Widget> children;
  final bool isLoading;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.mint,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.password, color: AppColors.teal),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: isLoading ? null : onClose,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _OtpCodeBox extends StatelessWidget {
  const _OtpCodeBox({required this.code});

  final String? code;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.teal.withValues(alpha: 0.18)),
      ),
      child: Text(
        code ?? '------',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: AppColors.teal,
          fontWeight: FontWeight.w900,
          letterSpacing: 6,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      color: AppColors.canvas,
      child: Row(
        children: [
          Icon(icon, color: AppColors.teal),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

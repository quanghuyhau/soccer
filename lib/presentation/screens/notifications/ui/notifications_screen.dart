import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:soccer/di/di.dart';
import 'package:soccer/domain/entities/app_models.dart';
import 'package:soccer/presentation/common/widgets/app_design.dart';
import 'package:soccer/presentation/common/widgets/base_screen.dart';
import 'package:soccer/presentation/screens/notifications/cubit/notifications_cubit.dart';
import 'package:soccer/presentation/screens/notifications/state/notifications_state.dart';
import 'package:soccer/utilities/utils/app_formatters.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => getIt<NotificationsCubit>(),
      child: BlocBuilder<NotificationsCubit, NotificationsState>(
        builder: (context, notificationsState) {
          return BaseAsyncScreen<List<NotificationHistoryItem>>(
            title: 'Thông báo',
            value: notificationsState,
            onRetry: () => context.read<NotificationsCubit>().load(),
            actions: [
              if (kDebugMode)
                IconButton(
                  tooltip: 'Tạo test SQLite',
                  onPressed: () => context
                      .read<NotificationsCubit>()
                      .createDebugNotification(),
                  icon: const Icon(Icons.bug_report_outlined),
                ),
              IconButton(
                tooltip: 'Đánh dấu đã đọc',
                onPressed: () =>
                    context.read<NotificationsCubit>().markAllAsRead(),
                icon: const Icon(Icons.done_all),
              ),
              IconButton(
                tooltip: 'Tải lại',
                onPressed: () => context.read<NotificationsCubit>().load(),
                icon: const Icon(Icons.refresh),
              ),
            ],
            data: (notifications) {
              final unreadCount = notifications
                  .where((notification) => !notification.isRead)
                  .length;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  AppHeroPanel(
                    title: 'Hộp thông báo',
                    subtitle: 'Lưu local bằng SQLite trên thiết bị',
                    icon: Icons.notifications_active_outlined,
                    trailing: AppStatusPill(
                      label: '$unreadCount mới',
                      color: AppColors.amber,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppMetricBubble(
                          icon: Icons.notifications_none,
                          label: 'Tổng thông báo',
                          value: notifications.length.toString(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppMetricBubble(
                          icon: Icons.mark_email_unread_outlined,
                          label: 'Chưa đọc',
                          value: unreadCount.toString(),
                          color: AppColors.coral,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (notifications.isEmpty)
                    const AppSurface(
                      child: Text('Chưa có thông báo nào được lưu.'),
                    )
                  else
                    ...notifications.map(
                      (notification) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _NotificationCard(notification: notification),
                      ),
                    ),
                  if (notifications.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.read<NotificationsCubit>().clear(),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Xóa lịch sử'),
                    ),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.notification});

  final NotificationHistoryItem notification;

  @override
  Widget build(BuildContext context) {
    final color = notification.isRead ? AppColors.muted : AppColors.teal;

    return InkWell(
      onTap: notification.isRead
          ? null
          : () =>
                context.read<NotificationsCubit>().markAsRead(notification.id),
      borderRadius: BorderRadius.circular(8),
      child: AppSurface(
        color: notification.isRead ? Colors.white : AppColors.mint,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.notifications, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      AppStatusPill(label: notification.type, color: color),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (notification.body.isNotEmpty) Text(notification.body),
                  const SizedBox(height: 8),
                  Text(
                    AppFormatters.dateTime(notification.receivedAt),
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

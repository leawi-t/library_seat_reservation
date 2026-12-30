import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../domain/notification_permission_status.dart';
import '../notification_providers.dart';

/// Explains why the reminder will not appear, and offers the fix. Shows
/// nothing when notifications are allowed.
class NotificationPermissionNotice extends ConsumerWidget {
  const NotificationPermissionNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(notificationPermissionProvider).value;
    final notifier = ref.read(notificationPermissionProvider.notifier);

    final (
      String message,
      String? action,
      VoidCallback? onPressed,
    ) = switch (status) {
      null || NotificationPermissionStatus.granted => ('', null, null),
      NotificationPermissionStatus.denied => (
        'Notifications are off. You will only see an in-app banner.',
        'Allow notifications',
        notifier.request,
      ),
      NotificationPermissionStatus.permanentlyDenied => (
        'Notifications are blocked. Turn them on in app settings.',
        'Open settings',
        notifier.openSettings,
      ),
      NotificationPermissionStatus.unavailable => (
        'Notifications are not available on this device. You will see '
            'an in-app banner.',
        null,
        null,
      ),
    };
    if (message.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: Theme.of(context).textTheme.bodySmall),
          if (action != null)
            TextButton(onPressed: onPressed, child: Text(action)),
        ],
      ),
    );
  }
}

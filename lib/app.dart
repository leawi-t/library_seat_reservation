import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/notifications/presentation/notification_providers.dart';

class App extends ConsumerStatefulWidget {
  const App({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The student may have changed permissions in system settings.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.read(notificationPermissionProvider.notifier).refresh();
        ref.invalidate(reminderSyncProvider);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(reminderSyncProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'LibSpace',
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}

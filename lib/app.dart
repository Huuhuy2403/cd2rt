import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/auth/auth_controller.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/remote/xemphim_api_client.dart';
import 'data/repositories/account_repository.dart';
import 'data/repositories/vsmov_repository.dart';
import 'features/home/controllers/home_controller.dart';

class _AuthSessionLoader extends StatefulWidget {
  const _AuthSessionLoader({required this.child});

  final Widget child;

  @override
  State<_AuthSessionLoader> createState() => _AuthSessionLoaderState();
}

class _AuthSessionLoaderState extends State<_AuthSessionLoader> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AuthController>().tryRestoreSession();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class XemphimApp extends StatelessWidget {
  const XemphimApp({
    super.key,
    required this.apiClient,
    required this.repository,
  });

  final XemphimApiClient apiClient;
  final VsmovRepository repository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<XemphimApiClient>.value(value: apiClient),
        Provider<VsmovRepository>.value(value: repository),
        Provider(create: (_) => AccountRepository()),
        ChangeNotifierProvider(
          create: (c) {
            return AuthController(c.read<AccountRepository>(), c.read<XemphimApiClient>());
          },
        ),
        ChangeNotifierProvider(
          create: (c) {
            final home = HomeController(c.read<VsmovRepository>());
            home.load();
            return home;
          },
        ),
      ],
      child: _AuthSessionLoader(
        child: MaterialApp.router(
          title: 'The Editorial Stream',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          routerConfig: appRouter,
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: mq.textScaler.clamp(
                  minScaleFactor: 0.85,
                  maxScaleFactor: 1.2,
                ),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
        ),
      ),
    );
  }
}

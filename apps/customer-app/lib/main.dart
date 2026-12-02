import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme.dart';
import 'core/fcm_service.dart';
import 'core/location_service.dart';
import 'features/auth/auth_provider.dart';
import 'features/auth/login_screen.dart';
import 'features/home/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FcmService().initialize();
  // Eagerly request location before the first frame so the permission dialog
  // appears as soon as the app launches.
  LocationService().getCurrentLocation().ignore();
  runApp(
    const ProviderScope(
      child: SimboDeliveryApp(),
    ),
  );
}

class SimboDeliveryApp extends ConsumerWidget {
  const SimboDeliveryApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    Widget homeWidget;
    switch (authState.status) {
      case AuthStatus.initial:
        homeWidget = const _SplashScreen();
        break;
      case AuthStatus.authenticated:
        homeWidget = const MainShell();
        break;
      case AuthStatus.loading:
      case AuthStatus.unauthenticated:
      case AuthStatus.error:
        homeWidget = const LoginScreen();
        break;
    }

    return MaterialApp(
      title: 'Yeroo Delivery',
      theme: SimboTheme.darkTheme,
      debugShowCheckedModeBanner: false,
      home: homeWidget,
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SimboTheme.backgroundDark,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipOval(
              child: Image.asset(
                'assets/images/app_icon.jpg',
                width: 110,
                height: 110,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 28),
            const CircularProgressIndicator(
              color: SimboTheme.primaryOrange,
              strokeWidth: 2.5,
            ),
          ],
        ),
      ),
    );
  }
}

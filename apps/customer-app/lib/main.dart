import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme.dart';
import 'features/auth/auth_provider.dart';
import 'features/auth/login_screen.dart';
import 'features/home/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
      case AuthStatus.loading:
        homeWidget = const Scaffold(
          body: Center(
            child: CircularProgressIndicator(color: SimboTheme.primaryGold),
          ),
        );
        break;
      case AuthStatus.authenticated:
        homeWidget = const HomeScreen();
        break;
      case AuthStatus.unauthenticated:
      case AuthStatus.error:
        homeWidget = const LoginScreen();
        break;
    }

    return MaterialApp(
      title: 'Simbo Delivery',
      theme: SimboTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      home: homeWidget,
    );
  }
}

import 'dart:async';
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
  runApp(const ProviderScope(child: SimboDeliveryApp()));
}

class SimboDeliveryApp extends ConsumerStatefulWidget {
  const SimboDeliveryApp({super.key});

  @override
  ConsumerState<SimboDeliveryApp> createState() => _SimboDeliveryAppState();
}

class _SimboDeliveryAppState extends ConsumerState<SimboDeliveryApp>
    with WidgetsBindingObserver {
  CustomerLocation? _location;
  bool _checkingLocation = true;
  bool _permissionPermanentlyDenied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadLocation(requestPermission: true, showLoading: false));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _location != null) {
      unawaited(_loadLocation(requestPermission: false));
    }
  }

  Future<void> _loadLocation({
    required bool requestPermission,
    bool showLoading = true,
  }) async {
    if (showLoading) setState(() => _checkingLocation = true);

    final locationService = ref.read(locationServiceProvider);
    final location = requestPermission
        ? await locationService.requestCurrentLocation()
        : await locationService.getCurrentLocation();
    final permanentlyDenied =
        location.trackingStatus == LocationTrackingStatus.permissionDenied &&
        await locationService.isPermissionPermanentlyDenied();
    if (!mounted) return;

    ref.read(selectedCustomerLocationProvider.notifier).state = location;
    setState(() {
      _location = location;
      _permissionPermanentlyDenied = permanentlyDenied;
      _checkingLocation = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeLocation =
        ref.watch(selectedCustomerLocationProvider) ?? _location;
    Widget homeWidget;
    if (_checkingLocation ||
        activeLocation?.trackingStatus != LocationTrackingStatus.gpsActive ||
        activeLocation?.isFallback != false) {
      homeWidget = _LocationRequiredScreen(
        isLoading: _checkingLocation,
        location: activeLocation,
        permissionPermanentlyDenied: _permissionPermanentlyDenied,
        onRetry: () => _loadLocation(requestPermission: true),
        onOpenAppSettings: () =>
            ref.read(locationServiceProvider).openAppSettings(),
        onOpenLocationSettings: () =>
            ref.read(locationServiceProvider).openLocationSettings(),
      );
    } else {
      final authState = ref.watch(authProvider);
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
    }

    return MaterialApp(
      title: 'Yeroo Delivery',
      theme: SimboTheme.darkTheme,
      debugShowCheckedModeBanner: false,
      home: homeWidget,
    );
  }
}

class _LocationRequiredScreen extends StatelessWidget {
  final bool isLoading;
  final CustomerLocation? location;
  final bool permissionPermanentlyDenied;
  final VoidCallback onRetry;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onOpenLocationSettings;

  const _LocationRequiredScreen({
    required this.isLoading,
    required this.location,
    required this.permissionPermanentlyDenied,
    required this.onRetry,
    required this.onOpenAppSettings,
    required this.onOpenLocationSettings,
  });

  @override
  Widget build(BuildContext context) {
    final serviceDisabled =
        location?.trackingStatus == LocationTrackingStatus.serviceDisabled;

    return Scaffold(
      backgroundColor: SimboTheme.backgroundDark,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.location_on_rounded,
                  color: SimboTheme.primaryOrange,
                  size: 64,
                ),
                const SizedBox(height: 20),
                Text(
                  isLoading
                      ? 'Checking your location'
                      : serviceDisabled
                      ? 'Turn on device location'
                      : 'Location access is required',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Delivery couriers use your device location to find you. Allow location access and keep device location turned on to use Yeroo Delivery.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: SimboTheme.textSecondary,
                    fontSize: 15,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                if (isLoading)
                  const CircularProgressIndicator(
                    color: SimboTheme.primaryOrange,
                  )
                else ...[
                  if (serviceDisabled)
                    OutlinedButton.icon(
                      onPressed: onOpenLocationSettings,
                      icon: const Icon(Icons.settings_rounded),
                      label: const Text('Open location settings'),
                    )
                  else if (permissionPermanentlyDenied)
                    OutlinedButton.icon(
                      onPressed: onOpenAppSettings,
                      icon: const Icon(Icons.settings_rounded),
                      label: const Text('Open app settings'),
                    ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.my_location_rounded),
                    label: const Text('Try again'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SimboTheme.primaryOrange,
                      foregroundColor: SimboTheme.backgroundDark,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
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
                'assets/images/app_icon.png',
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

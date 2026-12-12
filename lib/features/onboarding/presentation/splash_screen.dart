import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/database/local_storage_service.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/presentation/login_screen.dart';
import '../../location/presentation/location_selection_screen.dart';
import 'language_selection_screen.dart';
import 'main_dashboard_shell.dart';
import 'profile_setup_screen.dart';
import 'role_selection_screen.dart';

/// Branded splash screen that restores active login sessions and routes
/// authenticated users straight to their dashboard without re-login.
class SplashScreen extends ConsumerStatefulWidget {
  final Duration delay;

  const SplashScreen({
    super.key,
    this.delay = const Duration(milliseconds: 900),
  });

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateNext();
  }

  Future<void> _navigateNext() async {
    final results = await Future.wait<dynamic>([
      Future<void>.delayed(widget.delay),
      ref.read(authControllerProvider.notifier).refreshSession(),
    ]);
    if (!mounted) return;

    final status = results[1] as AuthFlowStatus;
    final Widget destination;
    switch (status) {
      case AuthFlowStatus.authenticated:
        destination = const MainDashboardShell();
      case AuthFlowStatus.needsRoles:
        destination = const RoleSelectionScreen();
      case AuthFlowStatus.needsLocation:
        destination = const LocationSelectionScreen();
      case AuthFlowStatus.needsProfile:
        destination = const ProfileSetupScreen();
      case AuthFlowStatus.unauthenticated:
        destination = LocalStorageService.instance.hasChosenLanguage()
            ? const LoginScreen()
            : const LanguageSelectionScreen();
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 180,
                  height: 220,
                  child: Image.asset(
                    'assets/images/uzhavan360_logo.jpg',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  AppConfig.appName,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryGreen,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('app_tagline'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: AppConfig.minReadableTextSize,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDarkGrey,
                  ),
                ),
                const SizedBox(height: 28),
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

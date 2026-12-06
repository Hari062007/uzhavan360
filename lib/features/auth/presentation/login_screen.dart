import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/uzhavan_button.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../location/presentation/location_selection_screen.dart';
import '../../onboarding/presentation/main_dashboard_shell.dart';
import '../../onboarding/presentation/profile_setup_screen.dart';
import '../../onboarding/presentation/role_selection_screen.dart';
import '../application/auth_controller.dart';

/// Simple single-step Google Sign-In Screen.
/// No verification code or Phone OTP required.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);

    ref.listen<AuthState>(authControllerProvider, (prev, next) {
      if (next.status == AuthFlowStatus.needsProfile &&
          prev?.status != AuthFlowStatus.needsProfile) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
        );
      } else if (next.status == AuthFlowStatus.needsLocation &&
          prev?.status != AuthFlowStatus.needsLocation) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LocationSelectionScreen()),
        );
      } else if (next.status == AuthFlowStatus.needsRoles &&
          prev?.status != AuthFlowStatus.needsRoles) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
        );
      } else if (next.status == AuthFlowStatus.authenticated &&
          prev?.status != AuthFlowStatus.authenticated) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const MainDashboardShell()),
        );
      }
    });

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        title: const Text(AppConfig.appName),
        actions: [
          IconButton(
            onPressed: () =>
                VoiceService.instance.speak(context.tr('login_voice_hint')),
            icon: const Icon(Icons.volume_up_rounded),
            tooltip: context.tr('voice_assistant_label'),
          ),
        ],
      ),
      floatingActionButton: FloatingVoiceButton(
        screenVoicePrompt: context.tr('login_voice_hint'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: SizedBox(
                    width: 150,
                    height: 180,
                    child: Image.asset(
                      'assets/images/uzhavan360_logo.jpg',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  context.tr('login_gmail_title'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 10),
                Text(
                  context.tr('login_gmail_sub'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: AppConfig.minReadableTextSize,
                    color: AppColors.textSecondaryGrey,
                  ),
                ),
                const SizedBox(height: 28),

                UzhavanCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      UzhavanButton(
                        label: context.tr('continue_with_google'),
                        icon: Icons.g_mobiledata_rounded,
                        isLoading: authState.isLoading,
                        onPressed: () => ref
                            .read(authControllerProvider.notifier)
                            .signInWithGoogle(),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(
                            Icons.check_circle_outline,
                            color: AppColors.primaryGreen,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              context.tr('phone_no_otp_note'),
                              style: const TextStyle(
                                fontSize: 16,
                                color: AppColors.textDarkGreen,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (authState.errorMessageKey != null) ...[
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.errorBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.errorRed),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: AppColors.errorRed,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                context.tr(authState.errorMessageKey!),
                                style: const TextStyle(
                                  fontSize: AppConfig.minReadableTextSize,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.errorRed,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (authState.technicalError != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            authState.technicalError!,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textDarkGrey,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 72),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

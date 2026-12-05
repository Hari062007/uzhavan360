import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/uzhavan_button.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../../shared/widgets/uzhavan_text_field.dart';
import '../../onboarding/presentation/phase1_shell_screen.dart';
import '../../onboarding/presentation/profile_setup_screen.dart';
import '../application/auth_controller.dart';
import 'email_verification_screen.dart';

/// Gmail-only Login Screen (Google Sign-In & Gmail Verification Code).
/// Phone OTP verification is intentionally disabled per user requirement.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSendGmailCode() async {
    FocusScope.of(context).unfocus();
    final ok = await ref
        .read(authControllerProvider.notifier)
        .sendGmailCode(_emailController.text);
    if (ok && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const EmailVerificationScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    ref.listen<AuthState>(authControllerProvider, (prev, next) {
      if (!mounted) return;
      if (next.status == AuthFlowStatus.needsProfile &&
          prev?.status != AuthFlowStatus.needsProfile) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
        );
      } else if (next.status == AuthFlowStatus.authenticated &&
          prev?.status != AuthFlowStatus.authenticated) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const Phase1ShellScreen()),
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: SizedBox(
                  width: 120,
                  height: 150,
                  child: Image.asset(
                    'assets/images/uzhavan360_logo.jpg',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.tr('login_gmail_title'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('login_gmail_sub'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: AppConfig.minReadableTextSize,
                  color: AppColors.textSecondaryGrey,
                ),
              ),
              const SizedBox(height: 20),

              // Primary Option 1: Continue with Google (Gmail)
              UzhavanButton(
                label: context.tr('continue_with_google'),
                icon: Icons.account_circle_outlined,
                isLoading: authState.isLoading,
                onPressed: () =>
                    ref.read(authControllerProvider.notifier).signInWithGoogle(),
              ),
              const SizedBox(height: 18),

              Row(
                children: [
                  const Expanded(child: Divider(color: AppColors.borderGreen)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      context.tr('or_divider'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondaryGrey,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider(color: AppColors.borderGreen)),
                ],
              ),
              const SizedBox(height: 18),

              // Option 2: Direct Gmail 6-digit verification code (Zero SMS cost/error)
              UzhavanCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    UzhavanTextField(
                      label: context.tr('gmail_label'),
                      hint: context.tr('gmail_placeholder'),
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      prefix: const Icon(
                        Icons.email_outlined,
                        color: AppColors.iconGreen,
                      ),
                    ),
                    const SizedBox(height: 16),
                    UzhavanButton(
                      label: context.tr('get_gmail_code_btn'),
                      icon: Icons.mark_email_read_outlined,
                      isOutlined: true,
                      isLoading: authState.isLoading,
                      onPressed: _handleSendGmailCode,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.cardLightGreenAlt,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.primaryGreen,
                    ),
                    const SizedBox(width: 12),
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
              ),

              if (authState.errorMessageKey != null) ...[
                const SizedBox(height: 16),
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
                        const SizedBox(height: 6),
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
    );
  }
}

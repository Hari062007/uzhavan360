import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/uzhavan_button.dart';
import '../../../shared/widgets/uzhavan_text_field.dart';
import '../../onboarding/presentation/phase1_shell_screen.dart';
import '../../onboarding/presentation/profile_setup_screen.dart';
import '../application/auth_controller.dart';

/// Screen to verify the 6-digit verification code sent to the user's Gmail.
class EmailVerificationScreen extends ConsumerStatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  ConsumerState<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState
    extends ConsumerState<EmailVerificationScreen> {
  final TextEditingController _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _handleVerify() async {
    FocusScope.of(context).unfocus();
    final nextStatus = await ref
        .read(authControllerProvider.notifier)
        .verifyGmailCode(_codeController.text);
    if (!mounted || nextStatus == null) return;

    if (nextStatus == AuthFlowStatus.needsProfile) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
        (_) => false,
      );
    } else if (nextStatus == AuthFlowStatus.authenticated) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const Phase1ShellScreen()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final email = authState.pendingEmail ?? '';

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        title: Text(context.tr('email_verify_title')),
        actions: [
          IconButton(
            onPressed: () =>
                VoiceService.instance.speak(context.tr('email_code_voice')),
            icon: const Icon(Icons.volume_up_rounded),
            tooltip: context.tr('voice_assistant_label'),
          ),
        ],
      ),
      floatingActionButton: FloatingVoiceButton(
        screenVoicePrompt: context.tr('email_code_voice'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.mark_email_unread_outlined,
                size: 64,
                color: AppColors.iconGreen,
              ),
              const SizedBox(height: 16),
              Text(
                context.tr('email_code_sent_to'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: AppConfig.minReadableTextSize,
                  color: AppColors.textSecondaryGrey,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                email,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDarkGreen,
                ),
              ),
              const SizedBox(height: 24),
              UzhavanTextField(
                label: context.tr('email_code_label'),
                hint: context.tr('email_code_hint'),
                controller: _codeController,
                keyboardType: TextInputType.number,
                prefix: const Icon(
                  Icons.pin_outlined,
                  color: AppColors.iconGreen,
                ),
              ),
              if (authState.errorMessageKey != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.errorBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.errorRed),
                  ),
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
              const SizedBox(height: 24),
              UzhavanButton(
                label: context.tr('verify_and_continue_btn'),
                icon: Icons.verified_user_outlined,
                isLoading: authState.isLoading,
                onPressed: _handleVerify,
              ),
              const SizedBox(height: 14),
              UzhavanButton(
                label: authState.resendSeconds > 0
                    ? '${context.tr('resend_code')} (${authState.resendSeconds}s)'
                    : context.tr('resend_code'),
                icon: Icons.refresh_rounded,
                isOutlined: true,
                onPressed: authState.resendSeconds == 0 && email.isNotEmpty
                    ? () => ref
                        .read(authControllerProvider.notifier)
                        .sendGmailCode(email)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

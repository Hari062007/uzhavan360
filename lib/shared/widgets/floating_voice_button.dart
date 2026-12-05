import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../services/voice/voice_service.dart';

/// Floating Voice Assistant button present on every major screen (Section 3 & 10).
class FloatingVoiceButton extends StatelessWidget {
  final String screenVoicePrompt;
  final VoidCallback? onPressed;

  const FloatingVoiceButton({
    super.key,
    required this.screenVoicePrompt,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      height: 64,
      child: FloatingActionButton(
        heroTag: null,
        tooltip: context.tr('voice_assistant_label'),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: AppColors.textOnPrimary,
        onPressed: onPressed ?? () => VoiceService.instance.speak(screenVoicePrompt),
        child: const Icon(
          Icons.mic_rounded,
          size: AppConfig.minLargeIconSize + 4,
        ),
      ),
    );
  }
}

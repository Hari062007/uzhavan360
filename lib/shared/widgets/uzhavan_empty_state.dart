import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../services/voice/voice_service.dart';
import 'uzhavan_button.dart';

/// Standard Empty State widget required across every dashboard (Section 12).
class UzhavanEmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const UzhavanEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          decoration: BoxDecoration(
            color: AppColors.cardLightGreen,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderSubtle, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 64,
                color: AppColors.iconGreen,
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: AppConfig.minReadableTextSize,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDarkGreen,
                ),
              ),
              const SizedBox(height: 12),
              IconButton(
                onPressed: () => VoiceService.instance.speak(message),
                tooltip: context.tr('voice_assistant_label'),
                icon: const Icon(
                  Icons.volume_up_rounded,
                  size: 32,
                  color: AppColors.primaryGreen,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 16),
                UzhavanButton(
                  label: actionLabel!,
                  icon: Icons.add_circle_outline,
                  onPressed: onAction,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

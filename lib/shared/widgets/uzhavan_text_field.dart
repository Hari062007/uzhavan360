import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';

/// Senior-friendly text field with >= 18sp readable text and optional Voice input button.
class UzhavanTextField extends StatelessWidget {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final TextInputType keyboardType;
  final Widget? prefix;
  final VoidCallback? onVoiceInputTap;
  final String? Function(String?)? validator;
  final int maxLines;

  const UzhavanTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.keyboardType = TextInputType.text,
    this.prefix,
    this.onVoiceInputTap,
    this.validator,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: AppConfig.minReadableTextSize,
            fontWeight: FontWeight.bold,
            color: AppColors.textDarkGreen,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          style: const TextStyle(
            fontSize: AppConfig.minReadableTextSize,
            color: AppColors.textDarkGrey,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: prefix,
            suffixIcon: onVoiceInputTap != null
                ? IconButton(
                    icon: const Icon(
                      Icons.mic,
                      color: AppColors.iconGreen,
                      size: AppConfig.minLargeIconSize,
                    ),
                    onPressed: onVoiceInputTap,
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/profile_avatar_widget.dart';
import '../../../shared/widgets/uzhavan_button.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../../shared/widgets/uzhavan_text_field.dart';
import '../../auth/application/auth_controller.dart';
import '../../location/presentation/location_selection_screen.dart';
import 'main_dashboard_shell.dart';

/// Profile Setup Screen collecting Name, Age, and 10-digit Phone Number.
/// Phone number is saved directly without SMS OTP verification.
class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  Uint8List? _avatarBytes;

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _captureVoiceName() async {
    await VoiceService.instance.startListening(
      onResult: (words) {
        if (mounted && words.trim().isNotEmpty) {
          setState(() => _nameController.text = words.trim());
        }
      },
    );
  }

  Future<void> _handleSaveProfile() async {
    FocusScope.of(context).unfocus();
    final parsedAge = int.tryParse(_ageController.text.trim()) ?? 0;

    final ok = await ref.read(authControllerProvider.notifier).saveProfile(
          fullName: _nameController.text,
          age: parsedAge,
          phoneNumber: _phoneController.text,
          avatarBytes: _avatarBytes,
        );

    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('profile_saved_success')),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
      final status = ref.read(authControllerProvider).status;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => status == AuthFlowStatus.authenticated
              ? const MainDashboardShell()
              : const LocationSelectionScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final email = ref.watch(authRepositoryProvider).currentUserEmail ?? '';

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        title: Text(context.tr('profile_setup_title')),
        actions: [
          IconButton(
            onPressed: () =>
                VoiceService.instance.speak(context.tr('profile_voice_hint')),
            icon: const Icon(Icons.volume_up_rounded),
            tooltip: context.tr('voice_assistant_label'),
          ),
        ],
      ),
      floatingActionButton: FloatingVoiceButton(
        screenVoicePrompt: context.tr('profile_voice_hint'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Column(
                  children: [
                    ProfileAvatarWidget(
                      previewBytes: _avatarBytes,
                      radius: 46,
                      editable: true,
                      onImagePicked: (bytes) =>
                          setState(() => _avatarBytes = bytes),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.tr('tap_to_add_photo'),
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondaryGrey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (email.isNotEmpty) ...[
                UzhavanCard(
                  child: Row(
                    children: [
                      const Icon(Icons.verified_outlined,
                          color: AppColors.primaryGreen),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('gmail_label'),
                              style: const TextStyle(
                                fontSize: 15,
                                color: AppColors.textSecondaryGrey,
                              ),
                            ),
                            Text(
                              email,
                              style: const TextStyle(
                                fontSize: AppConfig.minReadableTextSize,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textDarkGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              UzhavanTextField(
                label: context.tr('full_name_label'),
                hint: context.tr('full_name_hint'),
                controller: _nameController,
                prefix: const Icon(Icons.person_outline,
                    color: AppColors.iconGreen),
                onVoiceInputTap: _captureVoiceName,
              ),
              const SizedBox(height: 16),

              UzhavanTextField(
                label: context.tr('age_label'),
                hint: context.tr('age_hint'),
                controller: _ageController,
                keyboardType: TextInputType.number,
                prefix:
                    const Icon(Icons.cake_outlined, color: AppColors.iconGreen),
              ),
              const SizedBox(height: 16),

              UzhavanTextField(
                label: context.tr('phone_label'),
                hint: context.tr('phone_placeholder'),
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                prefix: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  child: Text(
                    AppConfig.defaultCountryCode,
                    style: TextStyle(
                      fontSize: AppConfig.minReadableTextSize,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryGreen,
                    ),
                  ),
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
                label: context.tr('save_profile_btn'),
                icon: Icons.check_circle_outline,
                isLoading: authState.isLoading,
                onPressed: _handleSaveProfile,
              ),
              const SizedBox(height: 72),
            ],
          ),
        ),
      ),
    );
  }
}

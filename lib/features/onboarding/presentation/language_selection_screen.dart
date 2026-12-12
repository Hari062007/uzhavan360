import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/localization/supported_languages.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/database/local_storage_service.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/uzhavan_button.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/presentation/login_screen.dart';
import '../../location/presentation/location_selection_screen.dart';
import 'main_dashboard_shell.dart';
import 'profile_setup_screen.dart';
import 'role_selection_screen.dart';

/// Language Selection Screen supporting 6 Indian & regional languages (Section 4).
/// Tamil is selected by default.
class LanguageSelectionScreen extends ConsumerWidget {
  const LanguageSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLocale = ref.watch(localeProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        title: Text(context.tr('select_language')),
        actions: [
          IconButton(
            onPressed: () => VoiceService.instance
                .speak(context.tr('voice_lang_instruction')),
            icon: const Icon(Icons.volume_up_rounded),
            tooltip: context.tr('voice_assistant_label'),
          ),
        ],
      ),
      floatingActionButton: FloatingVoiceButton(
        screenVoicePrompt: context.tr('voice_lang_instruction'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('choose_language_sub'),
                style: const TextStyle(
                  fontSize: AppConfig.minReadableTextSize,
                  color: AppColors.textDarkGrey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  itemCount: SupportedLanguages.all.length,
                  itemBuilder: (context, index) {
                    final lang = SupportedLanguages.all[index];
                    final isSelected =
                        currentLocale.languageCode == lang.code;

                    return UzhavanCard(
                      isSelected: isSelected,
                      onTap: () async {
                        await ref
                            .read(localeProvider.notifier)
                            .setLanguage(lang.code);
                        await VoiceService.instance.setLanguage(lang.code);
                      },
                      child: Row(
                        children: [
                          Icon(
                            isSelected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: AppColors.iconGreen,
                            size: AppConfig.minLargeIconSize,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lang.nativeName,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textDarkGreen,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  lang.englishName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: AppColors.textSecondaryGrey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              UzhavanButton(
                label: context.tr('continue_btn'),
                icon: Icons.arrow_forward_rounded,
                onPressed: () async {
                  await LocalStorageService.instance.setHasChosenLanguage(true);
                  if (!context.mounted) return;
                  final authStatus = ref.read(authControllerProvider).status;
                  Widget nextScreen;
                  switch (authStatus) {
                    case AuthFlowStatus.authenticated:
                      nextScreen = const MainDashboardShell();
                    case AuthFlowStatus.needsRoles:
                      nextScreen = const RoleSelectionScreen();
                    case AuthFlowStatus.needsLocation:
                      nextScreen = const LocationSelectionScreen();
                    case AuthFlowStatus.needsProfile:
                      nextScreen = const ProfileSetupScreen();
                    case AuthFlowStatus.unauthenticated:
                      nextScreen = const LoginScreen();
                  }
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => nextScreen),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

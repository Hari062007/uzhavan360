import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/profile_avatar_widget.dart';
import '../../../shared/widgets/uzhavan_button.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/presentation/login_screen.dart';
import '../../location/presentation/location_selection_screen.dart';
import 'language_selection_screen.dart';
import 'role_selection_screen.dart';

/// Shared User Profile Screen across Trader, Owner, and Worker roles (Section 5).
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _voiceEnabled = VoiceService.instance.isEnabled;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).currentUser;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UzhavanCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ProfileAvatarWidget(
                      avatarUrl: user?.avatarUrl,
                      radius: 34,
                      editable: true,
                      onImagePicked: (bytes) async {
                        await ref
                            .read(authControllerProvider.notifier)
                            .uploadAvatar(bytes);
                      },
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.fullName ?? '-',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDarkGreen,
                            ),
                          ),
                          if (user?.email != null && user!.email!.isNotEmpty)
                            Text(
                              user.email!,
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
                const Divider(height: 24),
                Text(
                  '${context.tr('phone_label')}: ${user?.phoneNumber ?? '-'}',
                  style: const TextStyle(fontSize: AppConfig.minReadableTextSize),
                ),
                const SizedBox(height: 6),
                Text(
                  '${context.tr('age_label')}: ${user?.age ?? '-'}',
                  style: const TextStyle(fontSize: AppConfig.minReadableTextSize),
                ),
                const SizedBox(height: 6),
                Text(
                  '${context.tr('panchayat_label')}: ${user?.panchayat ?? '-'}, ${user?.taluk ?? '-'}, ${user?.district ?? '-'}',
                  style: const TextStyle(fontSize: AppConfig.minReadableTextSize),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          UzhavanCard(
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: AppColors.primaryGreen,
              title: Text(
                context.tr('voice_assistant_label'),
                style: const TextStyle(
                  fontSize: AppConfig.minReadableTextSize,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDarkGreen,
                ),
              ),
              subtitle: Text(
                _voiceEnabled
                    ? context.tr('voice_assistant_on')
                    : context.tr('voice_assistant_off'),
                style: const TextStyle(fontSize: 16),
              ),
              value: _voiceEnabled,
              onChanged: (val) async {
                await VoiceService.instance.setEnabled(val);
                if (mounted) setState(() => _voiceEnabled = val);
              },
            ),
          ),
          const SizedBox(height: 12),

          UzhavanButton(
            label: context.tr('manage_roles_btn'),
            icon: Icons.switch_account_outlined,
            isOutlined: true,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const RoleSelectionScreen(returnAfterSave: true),
                ),
              );
            },
          ),
          const SizedBox(height: 12),

          UzhavanButton(
            label: context.tr('change_location_btn'),
            icon: Icons.location_on_outlined,
            isOutlined: true,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      const LocationSelectionScreen(returnAfterSave: true),
                ),
              );
            },
          ),
          const SizedBox(height: 12),

          UzhavanButton(
            label: context.tr('change_language'),
            icon: Icons.translate_rounded,
            isOutlined: true,
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => const LanguageSelectionScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 18),

          UzhavanButton(
            label: context.tr('logout_btn'),
            icon: Icons.logout_rounded,
            onPressed: () async {
              await ref.read(authControllerProvider.notifier).signOut();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
          ),
          const SizedBox(height: 72),
        ],
      ),
    );
  }
}

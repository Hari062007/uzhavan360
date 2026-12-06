import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/user_role.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/uzhavan_button.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../auth/application/auth_controller.dart';
import 'main_dashboard_shell.dart';

/// Multi-Role Selection Screen (Section 5).
/// A single user can enable one or multiple roles (Trader, Owner, Worker)
/// and switch dashboards without re-login.
class RoleSelectionScreen extends ConsumerStatefulWidget {
  final bool returnAfterSave;

  const RoleSelectionScreen({
    super.key,
    this.returnAfterSave = false,
  });

  @override
  ConsumerState<RoleSelectionScreen> createState() =>
      _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  final Set<UserRole> _selectedRoles = {};

  @override
  void initState() {
    super.initState();
    final userRoles = ref.read(authControllerProvider).currentUser?.roles ?? [];
    if (userRoles.isNotEmpty) {
      _selectedRoles.addAll(userRoles);
    }
  }

  IconData _iconForRole(UserRole role) {
    switch (role) {
      case UserRole.trader:
        return Icons.storefront_rounded;
      case UserRole.owner:
        return Icons.agriculture_rounded;
      case UserRole.worker:
        return Icons.engineering_rounded;
    }
  }

  String _descKeyForRole(UserRole role) {
    switch (role) {
      case UserRole.trader:
        return 'role_trader_desc';
      case UserRole.owner:
        return 'role_owner_desc';
      case UserRole.worker:
        return 'role_worker_desc';
    }
  }

  Future<void> _handleSave() async {
    final ok = await ref
        .read(authControllerProvider.notifier)
        .saveRoles(_selectedRoles.toList());
    if (!ok || !mounted) return;

    if (widget.returnAfterSave) {
      Navigator.of(context).pop(true);
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainDashboardShell()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        title: Text(context.tr('role_selection_title')),
        actions: [
          IconButton(
            onPressed: () =>
                VoiceService.instance.speak(context.tr('role_selection_voice')),
            icon: const Icon(Icons.volume_up_rounded),
            tooltip: context.tr('voice_assistant_label'),
          ),
        ],
      ),
      floatingActionButton: FloatingVoiceButton(
        screenVoicePrompt: context.tr('role_selection_voice'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('role_selection_sub'),
                style: const TextStyle(
                  fontSize: AppConfig.minReadableTextSize,
                  color: AppColors.textSecondaryGrey,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  children: UserRole.values.map((role) {
                    final isSelected = _selectedRoles.contains(role);
                    return UzhavanCard(
                      isSelected: isSelected,
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedRoles.remove(role);
                          } else {
                            _selectedRoles.add(role);
                          }
                        });
                      },
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: isSelected
                                ? AppColors.primaryGreen
                                : AppColors.backgroundWhite,
                            child: Icon(
                              _iconForRole(role),
                              size: 30,
                              color: isSelected
                                  ? AppColors.textOnPrimary
                                  : AppColors.iconGreen,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.tr(role.translationKey),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textDarkGreen,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  context.tr(_descKeyForRole(role)),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: AppColors.textDarkGrey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Checkbox(
                            value: isSelected,
                            activeColor: AppColors.primaryGreen,
                            onChanged: (checked) {
                              setState(() {
                                if (checked == true) {
                                  _selectedRoles.add(role);
                                } else {
                                  _selectedRoles.remove(role);
                                }
                              });
                            },
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              if (authState.errorMessageKey != null) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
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
              UzhavanButton(
                label: context.tr('continue_btn'),
                icon: Icons.check_circle_outline,
                isLoading: authState.isLoading,
                onPressed: _handleSave,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

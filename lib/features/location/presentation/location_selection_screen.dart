import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/location_node.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/searchable_dropdown_field.dart';
import '../../../shared/widgets/uzhavan_button.dart';
import '../../../shared/widgets/uzhavan_empty_state.dart';
import '../../auth/application/auth_controller.dart';
import '../../onboarding/presentation/role_selection_screen.dart';
import '../application/location_controller.dart';

/// Database-driven LGD Location Selection Screen (Section 4).
/// Country -> State -> District -> Taluk -> Panchayat / Village.
class LocationSelectionScreen extends ConsumerStatefulWidget {
  final bool returnAfterSave;

  const LocationSelectionScreen({
    super.key,
    this.returnAfterSave = false,
  });

  @override
  ConsumerState<LocationSelectionScreen> createState() =>
      _LocationSelectionScreenState();
}

class _LocationSelectionScreenState
    extends ConsumerState<LocationSelectionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(authControllerProvider).currentUser;
      ref.read(locationControllerProvider.notifier).loadLocations(
            initialDistrict: user?.district,
            initialTaluk: user?.taluk,
            initialPanchayat: user?.panchayat,
          );
    });
  }

  Future<void> _handleConfirm() async {
    final uid = ref.read(authRepositoryProvider).currentUserId;
    final ok = await ref
        .read(locationControllerProvider.notifier)
        .confirmSelection(uid);
    if (!ok || !mounted) return;

    await ref.read(authControllerProvider.notifier).refreshSession();
    if (!mounted) return;

    if (widget.returnAfterSave) {
      Navigator.of(context).pop(true);
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final locState = ref.watch(locationControllerProvider);
    final ctrl = ref.read(locationControllerProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        title: Text(context.tr('location_title')),
        actions: [
          IconButton(
            onPressed: () =>
                VoiceService.instance.speak(context.tr('location_voice_hint')),
            icon: const Icon(Icons.volume_up_rounded),
            tooltip: context.tr('voice_assistant_label'),
          ),
        ],
      ),
      floatingActionButton: FloatingVoiceButton(
        screenVoicePrompt: context.tr('location_voice_hint'),
      ),
      body: SafeArea(
        child: locState.isLoading
            ? const Center(child: CircularProgressIndicator())
            : locState.allVerifiedNodes.isEmpty
                ? UzhavanEmptyState(
                    icon: Icons.map_outlined,
                    message: context.tr('empty_lgd_locations'),
                    actionLabel: context.tr('retry_btn'),
                    onAction: () => ctrl.loadLocations(),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.tr('location_sub'),
                          style: const TextStyle(
                            fontSize: AppConfig.minReadableTextSize,
                            color: AppColors.textSecondaryGrey,
                          ),
                        ),
                        const SizedBox(height: 18),
                        SearchableDropdownField<String>(
                          label: context.tr('country_label'),
                          hint: context.tr('select_hint'),
                          value: locState.selectedCountry,
                          items: locState.countries,
                          itemLabel: (v) => v,
                          onSelected: ctrl.selectCountry,
                        ),
                        const SizedBox(height: 14),
                        SearchableDropdownField<String>(
                          label: context.tr('state_label'),
                          hint: context.tr('select_hint'),
                          value: locState.selectedState,
                          items: locState.states,
                          itemLabel: (v) => v,
                          enabled: locState.selectedCountry != null,
                          onSelected: ctrl.selectState,
                        ),
                        const SizedBox(height: 14),
                        SearchableDropdownField<String>(
                          label: context.tr('district_label'),
                          hint: context.tr('select_hint'),
                          value: locState.selectedDistrict,
                          items: locState.districts,
                          itemLabel: (v) => v,
                          enabled: locState.selectedState != null,
                          onSelected: ctrl.selectDistrict,
                        ),
                        const SizedBox(height: 14),
                        SearchableDropdownField<String>(
                          label: context.tr('taluk_label'),
                          hint: context.tr('select_hint'),
                          value: locState.selectedTaluk,
                          items: locState.taluks,
                          itemLabel: (v) => v,
                          enabled: locState.selectedDistrict != null,
                          onSelected: ctrl.selectTaluk,
                        ),
                        const SizedBox(height: 14),
                        SearchableDropdownField<LocationNode>(
                          label: context.tr('panchayat_label'),
                          hint: context.tr('select_hint'),
                          value: locState.selectedPanchayat,
                          items: locState.panchayats,
                          itemLabel: (n) => n.panchayatVillage,
                          itemSubtitle: (n) => n.lgdCode != null
                              ? 'LGD: ${n.lgdCode}${n.pincode != null ? ' • ${n.pincode}' : ''}'
                              : (n.pincode ?? ''),
                          enabled: locState.selectedTaluk != null,
                          onSelected: ctrl.selectPanchayat,
                        ),
                        if (locState.errorKey != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            context.tr(locState.errorKey!),
                            style: const TextStyle(
                              fontSize: AppConfig.minReadableTextSize,
                              fontWeight: FontWeight.bold,
                              color: AppColors.errorRed,
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        UzhavanButton(
                          label: context.tr('continue_btn'),
                          icon: Icons.check_circle_outline,
                          onPressed: _handleConfirm,
                        ),
                        const SizedBox(height: 72),
                      ],
                    ),
                  ),
      ),
    );
  }
}

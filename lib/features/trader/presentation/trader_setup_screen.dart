import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/crop_price.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/profile_avatar_widget.dart';
import '../../../shared/widgets/uzhavan_button.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../../shared/widgets/uzhavan_text_field.dart';
import '../../auth/application/auth_controller.dart';
import 'crop_icon_helper.dart';

/// Trader Profile & Traded Crops Setup Screen:
/// 1. Upload/update Trader Profile Picture + Shop Name.
/// 2. Add the crops this Trader trades (name + icon + default unit).
/// Next time, the Trader taps any saved crop and enters ONLY daily prices.
class TraderSetupScreen extends ConsumerStatefulWidget {
  const TraderSetupScreen({super.key});

  @override
  ConsumerState<TraderSetupScreen> createState() => _TraderSetupScreenState();
}

class _TraderSetupScreenState extends ConsumerState<TraderSetupScreen> {
  final _shopCtrl = TextEditingController();
  final _cropCtrl = TextEditingController();

  CropUnit _unit = CropUnit.kg;
  String _iconKey = 'eco';
  bool _loading = true;
  bool _savingShop = false;
  bool _addingCrop = false;
  List<TraderCrop> _crops = const [];
  String? _errorKey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _shopCtrl.dispose();
    _cropCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final user = ref.read(authControllerProvider).currentUser;
    if (user != null) {
      final repo = ref.read(cropPriceRepositoryProvider);
      final shop = await repo.fetchTraderShopName(user.id);
      final crops = await repo.fetchMyTradedCrops(user.id);
      if (mounted) {
        _shopCtrl.text = shop ?? '';
        _crops = crops;
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveShopProfile() async {
    final user = ref.read(authControllerProvider).currentUser;
    if (user == null) return;
    setState(() => _savingShop = true);
    try {
      await ref.read(cropPriceRepositoryProvider).saveTraderShopProfile(
            userId: user.id,
            shopName: _shopCtrl.text.trim().isEmpty
                ? user.fullName
                : _shopCtrl.text.trim(),
            district: user.district,
            taluk: user.taluk,
            panchayat: user.panchayat,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('trader_profile_saved')),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'error_title');
    } finally {
      if (mounted) setState(() => _savingShop = false);
    }
  }

  Future<void> _addCrop() async {
    FocusScope.of(context).unfocus();
    final user = ref.read(authControllerProvider).currentUser;
    if (user == null) {
      setState(() => _errorKey = 'auth_session_missing');
      return;
    }
    if (_cropCtrl.text.trim().isEmpty) {
      setState(() => _errorKey = 'crop_name_required');
      return;
    }

    setState(() {
      _addingCrop = true;
      _errorKey = null;
    });

    try {
      await ref.read(cropPriceRepositoryProvider).addTradedCrop(
            traderId: user.id,
            cropName: _cropCtrl.text.trim(),
            defaultUnit: _unit,
            iconKey: _iconKey,
          );
      _cropCtrl.clear();
      await _load();
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'error_title');
    } finally {
      if (mounted) setState(() => _addingCrop = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).currentUser;

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(title: Text(context.tr('trader_setup_title'))),
      floatingActionButton: FloatingVoiceButton(
        screenVoicePrompt: context.tr('trader_setup_voice'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Trader Profile Picture & Shop Name
                    UzhavanCard(
                      child: Column(
                        children: [
                          ProfileAvatarWidget(
                            avatarUrl: user?.avatarUrl,
                            radius: 46,
                            fallbackIcon: Icons.storefront_rounded,
                            editable: true,
                            onImagePicked: (bytes) => ref
                                .read(authControllerProvider.notifier)
                                .uploadAvatar(bytes),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.tr('tap_to_add_photo'),
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppColors.textSecondaryGrey,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 14),
                          UzhavanTextField(
                            label: context.tr('trader_shop_label'),
                            hint: context.tr('trader_shop_hint'),
                            controller: _shopCtrl,
                            prefix: const Icon(Icons.store_rounded,
                                color: AppColors.iconGreen),
                          ),
                          const SizedBox(height: 14),
                          UzhavanButton(
                            label: context.tr('save_btn'),
                            icon: Icons.check_circle_outline,
                            isOutlined: true,
                            isLoading: _savingShop,
                            onPressed: _saveShopProfile,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2. Add Crops You Trade
                    Text(
                      context.tr('trader_my_crops_heading'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    UzhavanCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          UzhavanTextField(
                            label: context.tr('crop_name_label'),
                            hint: context.tr('crop_name_hint'),
                            controller: _cropCtrl,
                            onVoiceInputTap: () =>
                                VoiceService.instance.startListening(
                              onResult: (w) {
                                if (mounted && w.trim().isNotEmpty) {
                                  setState(() => _cropCtrl.text = w.trim());
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            context.tr('pick_crop_icon'),
                            style: const TextStyle(
                              fontSize: AppConfig.minReadableTextSize,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDarkGreen,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 10,
                            children: CropIconHelper.options.map((opt) {
                              final selected = _iconKey == opt.key;
                              return InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => setState(() => _iconKey = opt.key),
                                child: Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.primaryGreen
                                        : AppColors.backgroundWhite,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppColors.primaryGreen,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Icon(
                                    opt.icon,
                                    size: 30,
                                    color: selected
                                        ? AppColors.textOnPrimary
                                        : AppColors.iconGreen,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            context.tr('select_unit_label'),
                            style: const TextStyle(
                              fontSize: AppConfig.minReadableTextSize,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDarkGreen,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: CropUnit.values.map((u) {
                              final selected = _unit == u;
                              return ChoiceChip(
                                label: Text(
                                  u.code.toUpperCase(),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: selected
                                        ? AppColors.textOnPrimary
                                        : AppColors.textDarkGreen,
                                  ),
                                ),
                                selected: selected,
                                selectedColor: AppColors.primaryGreen,
                                backgroundColor: AppColors.backgroundWhite,
                                onSelected: (_) => setState(() => _unit = u),
                              );
                            }).toList(),
                          ),
                          if (_errorKey != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              context.tr(_errorKey!),
                              style: const TextStyle(
                                color: AppColors.errorRed,
                                fontSize: AppConfig.minReadableTextSize,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          UzhavanButton(
                            label: context.tr('add_crop_btn'),
                            icon: Icons.add_circle_outline,
                            isLoading: _addingCrop,
                            onPressed: _addCrop,
                          ),
                        ],
                      ),
                    ),

                    if (_crops.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      ..._crops.map(
                        (c) => UzhavanCard(
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: AppColors.primaryGreen,
                                child: Icon(
                                  CropIconHelper.iconForKey(c.iconKey),
                                  color: AppColors.textOnPrimary,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.cropName,
                                      style: const TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textDarkGreen,
                                      ),
                                    ),
                                    Text(
                                      c.defaultUnit.code.toUpperCase(),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        color: AppColors.textSecondaryGrey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: AppColors.errorRed),
                                onPressed: () async {
                                  await ref
                                      .read(cropPriceRepositoryProvider)
                                      .deleteTradedCrop(c.id);
                                  _load();
                                },
                              ),
                            ],
                          ),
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

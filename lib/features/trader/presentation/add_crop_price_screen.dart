import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../domain/models/crop_price.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/uzhavan_button.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../../shared/widgets/uzhavan_text_field.dart';
import '../../auth/application/auth_controller.dart';
import 'crop_icon_helper.dart';
import 'trader_setup_screen.dart';

/// Trader Crop Price Upload Screen:
/// - If the Trader has configured traded crops in their Trader Profile,
///   shows large Icon Cards for 1-tap selection -> enter ONLY daily Quality 1/2/3 prices.
/// - Also supports manual entry, editing existing prices, and opening Trader Crop Setup.
class AddCropPriceScreen extends ConsumerStatefulWidget {
  final CropPrice? editingPrice;
  final TraderCrop? preselectedCrop;

  const AddCropPriceScreen({
    super.key,
    this.editingPrice,
    this.preselectedCrop,
  });

  @override
  ConsumerState<AddCropPriceScreen> createState() =>
      _AddCropPriceScreenState();
}

class _AddCropPriceScreenState extends ConsumerState<AddCropPriceScreen> {
  final TextEditingController _cropCtrl = TextEditingController();
  final TextEditingController _q1Ctrl = TextEditingController();
  final TextEditingController _q2Ctrl = TextEditingController();
  final TextEditingController _q3Ctrl = TextEditingController();

  CropUnit _unit = CropUnit.kg;
  List<TraderCrop> _savedCrops = const [];
  List<String> _userSuggestions = const [];
  bool _loadingCrops = true;
  bool _showManualForm = false;
  bool _isPreview = false;
  bool _isSaving = false;
  String? _errorKey;

  @override
  void initState() {
    super.initState();
    final edit = widget.editingPrice;
    final preset = widget.preselectedCrop;
    if (edit != null) {
      _cropCtrl.text = edit.cropName;
      _q1Ctrl.text = edit.quality1Price.toStringAsFixed(0);
      _q2Ctrl.text = edit.quality2Price.toStringAsFixed(0);
      _q3Ctrl.text = edit.quality3Price.toStringAsFixed(0);
      _unit = edit.unit;
      _showManualForm = true;
    } else if (preset != null) {
      _cropCtrl.text = preset.cropName;
      _unit = preset.defaultUnit;
      _showManualForm = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    final user = ref.read(authControllerProvider).currentUser;
    final repo = ref.read(cropPriceRepositoryProvider);
    final crops = user != null
        ? await repo.fetchMyTradedCrops(user.id)
        : const <TraderCrop>[];
    final suggestions = await repo.fetchUserEnteredCropSuggestions();

    if (mounted) {
      setState(() {
        _savedCrops = crops;
        _userSuggestions = suggestions;
        _loadingCrops = false;
        if (crops.isEmpty) {
          _showManualForm = true;
        }
      });
    }
  }

  @override
  void dispose() {
    _cropCtrl.dispose();
    _q1Ctrl.dispose();
    _q2Ctrl.dispose();
    _q3Ctrl.dispose();
    super.dispose();
  }

  void _selectPresetCrop(TraderCrop crop) {
    setState(() {
      _cropCtrl.text = crop.cropName;
      _unit = crop.defaultUnit;
      _showManualForm = true;
      _isPreview = false;
      _errorKey = null;
    });
  }

  void _goToPreview() {
    FocusScope.of(context).unfocus();
    if (_cropCtrl.text.trim().isEmpty) {
      setState(() => _errorKey = 'crop_name_required');
      return;
    }
    if (!Validators.isValidPositiveNumber(_q1Ctrl.text) ||
        !Validators.isValidPositiveNumber(_q2Ctrl.text) ||
        !Validators.isValidPositiveNumber(_q3Ctrl.text)) {
      setState(() => _errorKey = 'price_invalid');
      return;
    }
    setState(() {
      _errorKey = null;
      _isPreview = true;
    });
  }

  Future<void> _confirmAndSave() async {
    final user = ref.read(authControllerProvider).currentUser;
    if (user == null) {
      setState(() => _errorKey = 'auth_session_missing');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorKey = null;
    });

    try {
      final repo = ref.read(cropPriceRepositoryProvider);
      final shopName = await repo.fetchTraderShopName(user.id);
      await repo.saveCropPrice(
        existingId: widget.editingPrice?.id,
        traderId: user.id,
        traderName:
            (shopName != null && shopName.isNotEmpty) ? shopName : user.fullName,
        traderAvatarUrl: user.avatarUrl,
        cropName: _cropCtrl.text.trim(),
        unit: _unit,
        quality1Price: double.parse(_q1Ctrl.text.trim()),
        quality2Price: double.parse(_q2Ctrl.text.trim()),
        quality3Price: double.parse(_q3Ctrl.text.trim()),
        district: user.district,
        taluk: user.taluk,
        panchayat: user.panchayat,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('price_saved_success')),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorKey = 'error_title';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        title: Text(context.tr('trader_add_price')),
        actions: [
          IconButton(
            tooltip: context.tr('trader_setup_title'),
            icon: const Icon(Icons.tune_rounded),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TraderSetupScreen()),
              );
              _loadData();
            },
          ),
        ],
      ),
      floatingActionButton: FloatingVoiceButton(
        screenVoicePrompt: context.tr('trader_price_voice'),
      ),
      body: SafeArea(
        child: _loadingCrops
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _isPreview
                    ? _buildPreview(context)
                    : (!_showManualForm && _savedCrops.isNotEmpty)
                        ? _buildCropPicker(context)
                        : _buildForm(context),
              ),
      ),
    );
  }

  Widget _buildCropPicker(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr('select_traded_crop_daily'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.05,
          ),
          itemCount: _savedCrops.length,
          itemBuilder: (ctx, i) {
            final crop = _savedCrops[i];
            return UzhavanCard(
              onTap: () => _selectPresetCrop(crop),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.primaryGreen,
                    child: Icon(
                      CropIconHelper.iconForKey(crop.iconKey),
                      color: AppColors.textOnPrimary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    crop.cropName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: AppConfig.minReadableTextSize,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDarkGreen,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    crop.defaultUnit.code.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondaryGrey,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 18),
        UzhavanButton(
          label: context.tr('trader_setup_title'),
          icon: Icons.add_circle_outline,
          isOutlined: true,
          onPressed: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TraderSetupScreen()),
            );
            _loadData();
          },
        ),
        const SizedBox(height: 12),
        UzhavanButton(
          label: context.tr('enter_other_crop_btn'),
          icon: Icons.edit_note_rounded,
          isOutlined: true,
          onPressed: () => setState(() => _showManualForm = true),
        ),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _buildForm(BuildContext context) {
    final isLockedCrop = _savedCrops.any((c) => c.cropName == _cropCtrl.text);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_savedCrops.isNotEmpty) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.apps_rounded, color: AppColors.primaryGreen),
              label: Text(
                context.tr('select_traded_crop_daily'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryGreen,
                ),
              ),
              onPressed: () => setState(() => _showManualForm = false),
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (isLockedCrop)
          UzhavanCard(
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.primaryGreen,
                  child: Icon(Icons.eco_rounded, color: AppColors.textOnPrimary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    '${_cropCtrl.text} (${_unit.code.toUpperCase()})',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDarkGreen,
                    ),
                  ),
                ),
              ],
            ),
          )
        else ...[
          UzhavanTextField(
            label: context.tr('crop_name_label'),
            hint: context.tr('crop_name_hint'),
            controller: _cropCtrl,
            onVoiceInputTap: () => VoiceService.instance.startListening(
              onResult: (words) {
                if (mounted && words.trim().isNotEmpty) {
                  setState(() => _cropCtrl.text = words.trim());
                }
              },
            ),
          ),
          if (_userSuggestions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _userSuggestions.take(8).map((name) {
                return ActionChip(
                  backgroundColor: AppColors.cardLightGreen,
                  label: Text(name, style: const TextStyle(fontSize: 16)),
                  onPressed: () => setState(() => _cropCtrl.text = name),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 18),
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
            spacing: 10,
            children: CropUnit.values.map((u) {
              final selected = _unit == u;
              return ChoiceChip(
                label: Text(
                  u.code.toUpperCase(),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: selected
                        ? AppColors.textOnPrimary
                        : AppColors.textDarkGreen,
                  ),
                ),
                selected: selected,
                selectedColor: AppColors.primaryGreen,
                backgroundColor: AppColors.cardLightGreen,
                onSelected: (_) => setState(() => _unit = u),
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: 18),
        UzhavanTextField(
          label: context.tr('quality_1_price'),
          hint: '0',
          controller: _q1Ctrl,
          keyboardType: TextInputType.number,
          prefix: const Icon(Icons.looks_one_rounded, color: AppColors.iconGreen),
        ),
        const SizedBox(height: 14),
        UzhavanTextField(
          label: context.tr('quality_2_price'),
          hint: '0',
          controller: _q2Ctrl,
          keyboardType: TextInputType.number,
          prefix: const Icon(Icons.looks_two_rounded, color: AppColors.iconGreen),
        ),
        const SizedBox(height: 14),
        UzhavanTextField(
          label: context.tr('quality_3_price'),
          hint: '0',
          controller: _q3Ctrl,
          keyboardType: TextInputType.number,
          prefix: const Icon(Icons.looks_3_rounded, color: AppColors.iconGreen),
        ),
        if (_errorKey != null) ...[
          const SizedBox(height: 14),
          Text(
            context.tr(_errorKey!),
            style: const TextStyle(
              fontSize: AppConfig.minReadableTextSize,
              fontWeight: FontWeight.bold,
              color: AppColors.errorRed,
            ),
          ),
        ],
        const SizedBox(height: 24),
        UzhavanButton(
          label: context.tr('preview_btn'),
          icon: Icons.preview_rounded,
          onPressed: _goToPreview,
        ),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _buildPreview(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UzhavanCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _cropCtrl.text.trim(),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                '${context.tr('select_unit_label')}: ${_unit.code.toUpperCase()}',
                style: const TextStyle(fontSize: AppConfig.minReadableTextSize),
              ),
              const Divider(height: 24),
              Text(
                '${context.tr('quality_1_price')}: ₹${_q1Ctrl.text.trim()}',
                style: const TextStyle(
                  fontSize: AppConfig.minReadableTextSize,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${context.tr('quality_2_price')}: ₹${_q2Ctrl.text.trim()}',
                style: const TextStyle(
                  fontSize: AppConfig.minReadableTextSize,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${context.tr('quality_3_price')}: ₹${_q3Ctrl.text.trim()}',
                style: const TextStyle(
                  fontSize: AppConfig.minReadableTextSize,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        if (_errorKey != null) ...[
          const SizedBox(height: 12),
          Text(
            context.tr(_errorKey!),
            style: const TextStyle(color: AppColors.errorRed, fontSize: 18),
          ),
        ],
        const SizedBox(height: 20),
        UzhavanButton(
          label: context.tr('confirm_save_btn'),
          icon: Icons.check_circle_outline,
          isLoading: _isSaving,
          onPressed: _confirmAndSave,
        ),
        const SizedBox(height: 12),
        UzhavanButton(
          label: context.tr('edit_btn'),
          isOutlined: true,
          onPressed: () => setState(() => _isPreview = false),
        ),
        const SizedBox(height: 72),
      ],
    );
  }
}

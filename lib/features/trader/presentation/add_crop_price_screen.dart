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

/// 5-Step Trader Crop Price Submission Screen (Section 6).
/// Crop names are NOT predefined; suggestions come only from registered users' DB entries.
class AddCropPriceScreen extends ConsumerStatefulWidget {
  final CropPrice? editingPrice;

  const AddCropPriceScreen({super.key, this.editingPrice});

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
  List<String> _userSuggestions = const [];
  bool _isPreview = false;
  bool _isSaving = false;
  String? _errorKey;

  @override
  void initState() {
    super.initState();
    final edit = widget.editingPrice;
    if (edit != null) {
      _cropCtrl.text = edit.cropName;
      _q1Ctrl.text = edit.quality1Price.toStringAsFixed(0);
      _q2Ctrl.text = edit.quality2Price.toStringAsFixed(0);
      _q3Ctrl.text = edit.quality3Price.toStringAsFixed(0);
      _unit = edit.unit;
    }
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    final list = await ref
        .read(cropPriceRepositoryProvider)
        .fetchUserEnteredCropSuggestions();
    if (mounted) setState(() => _userSuggestions = list);
  }

  @override
  void dispose() {
    _cropCtrl.dispose();
    _q1Ctrl.dispose();
    _q2Ctrl.dispose();
    _q3Ctrl.dispose();
    super.dispose();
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
      await ref.read(cropPriceRepositoryProvider).saveCropPrice(
            existingId: widget.editingPrice?.id,
            traderId: user.id,
            traderName: user.fullName,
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
      appBar: AppBar(title: Text(context.tr('trader_add_price'))),
      floatingActionButton: FloatingVoiceButton(
        screenVoicePrompt: context.tr('trader_price_voice'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: _isPreview ? _buildPreview(context) : _buildForm(context),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
        const SizedBox(height: 18),
        UzhavanTextField(
          label: context.tr('quality_1_price'),
          hint: '0',
          controller: _q1Ctrl,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 14),
        UzhavanTextField(
          label: context.tr('quality_2_price'),
          hint: '0',
          controller: _q2Ctrl,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 14),
        UzhavanTextField(
          label: context.tr('quality_3_price'),
          hint: '0',
          controller: _q3Ctrl,
          keyboardType: TextInputType.number,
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

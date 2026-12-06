import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../domain/models/location_node.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/searchable_dropdown_field.dart';
import '../../../shared/widgets/uzhavan_button.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../../shared/widgets/uzhavan_text_field.dart';
import '../../auth/application/auth_controller.dart';

/// Owner Create Job Post Screen (Section 7):
/// Form (with voice input) -> Preview -> Confirm -> Publish.
class CreateJobPostScreen extends ConsumerStatefulWidget {
  const CreateJobPostScreen({super.key});

  @override
  ConsumerState<CreateJobPostScreen> createState() =>
      _CreateJobPostScreenState();
}

class _CreateJobPostScreenState extends ConsumerState<CreateJobPostScreen> {
  final _workTypeCtrl = TextEditingController();
  final _workersCtrl = TextEditingController();
  final _daysCtrl = TextEditingController(text: '1');
  final _wageCtrl = TextEditingController();
  final _hoursCtrl = TextEditingController(text: '8:00 AM - 2:00 PM');
  final _descCtrl = TextEditingController();

  DateTime _startDate = DateTime.now().add(const Duration(days: 1));
  bool _foodAvailable = false;
  bool _transportAvailable = false;
  List<LocationNode> _lgdNodes = const [];
  LocationNode? _selectedPanchayat;
  bool _isPreview = false;
  bool _isSaving = false;
  String? _errorKey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadLgd());
  }

  Future<void> _loadLgd() async {
    final user = ref.read(authControllerProvider).currentUser;
    final list = await ref
        .read(locationRepositoryProvider)
        .fetchVerifiedLocations(taluk: user?.taluk);
    if (!mounted) return;
    setState(() {
      _lgdNodes = list;
      if (user != null && list.isNotEmpty) {
        final match = list.where((n) => n.panchayatVillage == user.panchayat);
        _selectedPanchayat = match.isNotEmpty ? match.first : list.first;
      }
    });
  }

  @override
  void dispose() {
    _workTypeCtrl.dispose();
    _workersCtrl.dispose();
    _daysCtrl.dispose();
    _wageCtrl.dispose();
    _hoursCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _goPreview() {
    FocusScope.of(context).unfocus();
    if (_workTypeCtrl.text.trim().isEmpty ||
        !Validators.isValidPositiveInt(_workersCtrl.text) ||
        !Validators.isValidPositiveInt(_daysCtrl.text) ||
        !Validators.isValidPositiveNumber(_wageCtrl.text) ||
        _hoursCtrl.text.trim().isEmpty) {
      setState(() => _errorKey = 'job_form_invalid');
      return;
    }
    setState(() {
      _errorKey = null;
      _isPreview = true;
    });
  }

  Future<void> _publish() async {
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
      await ref.read(jobRepositoryProvider).createJobPost(
            ownerId: user.id,
            workType: _workTypeCtrl.text.trim(),
            workersNeeded: int.parse(_workersCtrl.text.trim()),
            daysCount: int.parse(_daysCtrl.text.trim()),
            startDate: _startDate,
            dailyWage: double.parse(_wageCtrl.text.trim()),
            workingHours: _hoursCtrl.text.trim(),
            foodAvailable: _foodAvailable,
            transportAvailable: _transportAvailable,
            district: _selectedPanchayat?.district ?? user.district,
            taluk: _selectedPanchayat?.taluk ?? user.taluk,
            panchayatLocation:
                _selectedPanchayat?.panchayatVillage ?? user.panchayat,
            description: _descCtrl.text.trim(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('job_published_success')),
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
      appBar: AppBar(title: Text(context.tr('owner_create_job'))),
      floatingActionButton: FloatingVoiceButton(
        screenVoicePrompt: context.tr('owner_create_job'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: _isPreview ? _buildPreview() : _buildForm(),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UzhavanTextField(
          label: context.tr('work_type_label'),
          hint: context.tr('work_type_hint'),
          controller: _workTypeCtrl,
          onVoiceInputTap: () => VoiceService.instance.startListening(
            onResult: (w) {
              if (mounted && w.trim().isNotEmpty) {
                setState(() => _workTypeCtrl.text = w.trim());
              }
            },
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: UzhavanTextField(
                label: context.tr('workers_needed_label'),
                hint: '5',
                controller: _workersCtrl,
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: UzhavanTextField(
                label: context.tr('days_count_label'),
                hint: '1',
                controller: _daysCtrl,
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        UzhavanCard(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _startDate,
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 180)),
            );
            if (picked != null) setState(() => _startDate = picked);
          },
          child: Row(
            children: [
              const Icon(Icons.calendar_today_rounded,
                  color: AppColors.iconGreen),
              const SizedBox(width: 12),
              Text(
                '${context.tr('start_date_label')}: ${DateFormat('dd MMM yyyy').format(_startDate)}',
                style: const TextStyle(
                  fontSize: AppConfig.minReadableTextSize,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        UzhavanTextField(
          label: context.tr('daily_wage_label'),
          hint: '600',
          controller: _wageCtrl,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 14),
        UzhavanTextField(
          label: context.tr('working_hours_label'),
          hint: '8:00 AM - 2:00 PM',
          controller: _hoursCtrl,
        ),
        const SizedBox(height: 14),
        if (_lgdNodes.isNotEmpty) ...[
          SearchableDropdownField<LocationNode>(
            label: context.tr('panchayat_label'),
            hint: context.tr('select_hint'),
            value: _selectedPanchayat,
            items: _lgdNodes,
            itemLabel: (n) => '${n.panchayatVillage} (${n.taluk})',
            onSelected: (n) => setState(() => _selectedPanchayat = n),
          ),
          const SizedBox(height: 14),
        ],
        UzhavanCard(
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.primaryGreen,
                title: Text(
                  context.tr('food_available_label'),
                  style: const TextStyle(
                      fontSize: AppConfig.minReadableTextSize,
                      fontWeight: FontWeight.w600),
                ),
                value: _foodAvailable,
                onChanged: (v) => setState(() => _foodAvailable = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.primaryGreen,
                title: Text(
                  context.tr('transport_available_label'),
                  style: const TextStyle(
                      fontSize: AppConfig.minReadableTextSize,
                      fontWeight: FontWeight.w600),
                ),
                value: _transportAvailable,
                onChanged: (v) => setState(() => _transportAvailable = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        UzhavanTextField(
          label: context.tr('description_label'),
          hint: context.tr('description_hint'),
          controller: _descCtrl,
          maxLines: 3,
          onVoiceInputTap: () => VoiceService.instance.startListening(
            onResult: (w) {
              if (mounted && w.trim().isNotEmpty) {
                setState(() => _descCtrl.text = w.trim());
              }
            },
          ),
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
        const SizedBox(height: 20),
        UzhavanButton(
          label: context.tr('preview_btn'),
          icon: Icons.preview_rounded,
          onPressed: _goPreview,
        ),
        const SizedBox(height: 72),
      ],
    );
  }

  Widget _buildPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UzhavanCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _workTypeCtrl.text.trim(),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 10),
              Text(
                '${context.tr('workers_needed_label')}: ${_workersCtrl.text.trim()}',
                style: const TextStyle(fontSize: AppConfig.minReadableTextSize),
              ),
              Text(
                '${context.tr('days_count_label')}: ${_daysCtrl.text.trim()}',
                style: const TextStyle(fontSize: AppConfig.minReadableTextSize),
              ),
              Text(
                '${context.tr('daily_wage_label')}: ₹${_wageCtrl.text.trim()}',
                style: const TextStyle(
                  fontSize: AppConfig.minReadableTextSize,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${context.tr('start_date_label')}: ${DateFormat('dd MMM yyyy').format(_startDate)}',
                style: const TextStyle(fontSize: AppConfig.minReadableTextSize),
              ),
              if (_selectedPanchayat != null)
                Text(
                  '${context.tr('panchayat_label')}: ${_selectedPanchayat!.panchayatVillage}',
                  style: const TextStyle(fontSize: AppConfig.minReadableTextSize),
                ),
            ],
          ),
        ),
        if (_errorKey != null) ...[
          const SizedBox(height: 12),
          Text(context.tr(_errorKey!),
              style: const TextStyle(color: AppColors.errorRed, fontSize: 18)),
        ],
        const SizedBox(height: 20),
        UzhavanButton(
          label: context.tr('publish_job_btn'),
          icon: Icons.publish_rounded,
          isLoading: _isSaving,
          onPressed: _publish,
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

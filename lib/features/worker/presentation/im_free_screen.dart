import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/uzhavan_button.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../../shared/widgets/uzhavan_text_field.dart';
import '../../auth/application/auth_controller.dart';

class ImFreeScreen extends ConsumerStatefulWidget {
  const ImFreeScreen({super.key});

  @override
  ConsumerState<ImFreeScreen> createState() => _ImFreeScreenState();
}

class _ImFreeScreenState extends ConsumerState<ImFreeScreen> {
  final _workTypeCtrl = TextEditingController();
  final _groupSizeCtrl = TextEditingController(text: '2');
  DateTime _fromDate = DateTime.now();
  DateTime _toDate = DateTime.now().add(const Duration(days: 5));
  bool _isGroup = false;
  bool _saving = false;
  String? _errorKey;

  @override
  void dispose() {
    _workTypeCtrl.dispose();
    _groupSizeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final user = ref.read(authControllerProvider).currentUser;
    if (user == null) {
      setState(() => _errorKey = 'auth_session_missing');
      return;
    }
    if (_workTypeCtrl.text.trim().isEmpty) {
      setState(() => _errorKey = 'job_form_invalid');
      return;
    }
    var groupSize = 1;
    if (_isGroup) {
      if (!Validators.isValidPositiveInt(_groupSizeCtrl.text) ||
          int.parse(_groupSizeCtrl.text.trim()) < 2) {
        setState(() => _errorKey = 'group_size_min_two');
        return;
      }
      groupSize = int.parse(_groupSizeCtrl.text.trim());
    }

    setState(() {
      _saving = true;
      _errorKey = null;
    });

    try {
      await ref.read(workerAvailabilityRepositoryProvider).postAvailability(
            workerId: user.id,
            workerName: user.fullName,
            availableFrom: _fromDate,
            availableTo: _toDate,
            workType: _workTypeCtrl.text.trim(),
            isGroup: _isGroup,
            groupSize: groupSize,
            district: user.district,
            taluk: user.taluk,
            panchayat: user.panchayat,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('availability_saved_success')),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorKey = 'error_title';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(title: Text(context.tr('worker_im_free'))),
      floatingActionButton: FloatingVoiceButton(
        screenVoicePrompt: context.tr('worker_im_free'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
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
              UzhavanCard(
                onTap: () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 90)),
                    initialDateRange:
                        DateTimeRange(start: _fromDate, end: _toDate),
                  );
                  if (picked != null) {
                    setState(() {
                      _fromDate = picked.start;
                      _toDate = picked.end;
                    });
                  }
                },
                child: Row(
                  children: [
                    const Icon(Icons.date_range_rounded,
                        color: AppColors.iconGreen),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${DateFormat('dd MMM').format(_fromDate)} - ${DateFormat('dd MMM yyyy').format(_toDate)}',
                        style: const TextStyle(
                          fontSize: AppConfig.minReadableTextSize,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              UzhavanCard(
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.primaryGreen,
                  title: Text(
                    context.tr('group_label'),
                    style: const TextStyle(
                      fontSize: AppConfig.minReadableTextSize,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  value: _isGroup,
                  onChanged: (v) => setState(() => _isGroup = v),
                ),
              ),
              if (_isGroup) ...[
                const SizedBox(height: 14),
                UzhavanTextField(
                  label: context.tr('group_size_label'),
                  hint: '2',
                  controller: _groupSizeCtrl,
                  keyboardType: TextInputType.number,
                ),
              ],
              if (_errorKey != null) ...[
                const SizedBox(height: 12),
                Text(
                  context.tr(_errorKey!),
                  style: const TextStyle(
                    fontSize: AppConfig.minReadableTextSize,
                    fontWeight: FontWeight.bold,
                    color: AppColors.errorRed,
                  ),
                ),
              ],
              const SizedBox(height: 22),
              UzhavanButton(
                label: context.tr('submit_btn'),
                icon: Icons.check_circle_outline,
                isLoading: _saving,
                onPressed: _submit,
              ),
              const SizedBox(height: 72),
            ],
          ),
        ),
      ),
    );
  }
}

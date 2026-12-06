import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/app_providers.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../domain/models/job_post.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/uzhavan_button.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../../shared/widgets/uzhavan_text_field.dart';
import '../../auth/application/auth_controller.dart';

/// Worker Job Detail & Application Flow (Section 8):
/// Two large cards: GROUP (குழு) and INDIVIDUAL (தனி நபர்) + vacancy validation.
class JobDetailScreen extends ConsumerStatefulWidget {
  final JobPost job;

  const JobDetailScreen({super.key, required this.job});

  @override
  ConsumerState<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends ConsumerState<JobDetailScreen> {
  ApplicationType? _selectedType;
  final _groupSizeCtrl = TextEditingController(text: '2');
  final _leaderCtrl = TextEditingController();
  final _membersCtrl = TextEditingController();
  bool _sharePhoneConsent = true;
  bool _submitting = false;
  String? _errorKey;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).currentUser;
    if (user != null) {
      _leaderCtrl.text = user.fullName;
    }
  }

  @override
  void dispose() {
    _groupSizeCtrl.dispose();
    _leaderCtrl.dispose();
    _membersCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final user = ref.read(authControllerProvider).currentUser;
    if (user == null) {
      setState(() => _errorKey = 'auth_session_missing');
      return;
    }
    if (_selectedType == null) {
      setState(() => _errorKey = 'select_application_type');
      return;
    }

    var groupSize = 1;
    if (_selectedType == ApplicationType.group) {
      if (!Validators.isValidPositiveInt(_groupSizeCtrl.text)) {
        setState(() => _errorKey = 'group_size_invalid');
        return;
      }
      groupSize = int.parse(_groupSizeCtrl.text.trim());
      if (groupSize < 2) {
        setState(() => _errorKey = 'group_size_min_two');
        return;
      }
      if (_leaderCtrl.text.trim().isEmpty) {
        setState(() => _errorKey = 'name_invalid');
        return;
      }
    }

    setState(() {
      _submitting = true;
      _errorKey = null;
    });

    try {
      await ref.read(jobRepositoryProvider).submitApplication(
            job: widget.job,
            workerId: user.id,
            applicationType: _selectedType!,
            groupLeaderName: _leaderCtrl.text.trim(),
            groupSize: groupSize,
            memberDetails: _membersCtrl.text.trim(),
            shareContactConsent: _sharePhoneConsent,
            contactPhone: user.phoneNumber,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('application_submitted_success')),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
      Navigator.of(context).pop(true);
    } on ValidationFailure catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _errorKey = e.messageKey;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _errorKey = 'error_title';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    final speechSummary =
        '${job.workType}, ₹${job.dailyWage.toStringAsFixed(0)}, ${job.panchayatLocation}, ${job.remainingVacancies}';

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        title: Text(job.workType),
        actions: [
          IconButton(
            onPressed: () => VoiceService.instance.speak(speechSummary),
            icon: const Icon(Icons.volume_up_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingVoiceButton(screenVoicePrompt: speechSummary),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              UzhavanCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${context.tr('daily_wage_label')}: ₹${job.dailyWage.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDarkGreen,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${context.tr('start_date_label')}: ${DateFormat('dd MMM yyyy').format(job.startDate)} (${job.daysCount} ${context.tr('days_label')})',
                      style: const TextStyle(
                          fontSize: AppConfig.minReadableTextSize),
                    ),
                    Text(
                      '${context.tr('working_hours_label')}: ${job.workingHours}',
                      style: const TextStyle(
                          fontSize: AppConfig.minReadableTextSize),
                    ),
                    Text(
                      '${context.tr('vacancies_left')}: ${job.remainingVacancies}/${job.workersNeeded}',
                      style: const TextStyle(
                        fontSize: AppConfig.minReadableTextSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${context.tr('panchayat_label')}: ${job.panchayatLocation}, ${job.taluk}',
                      style: const TextStyle(
                          fontSize: AppConfig.minReadableTextSize),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (job.foodAvailable)
                          Chip(label: Text(context.tr('food_available_label'))),
                        if (job.transportAvailable)
                          Chip(
                            label: Text(
                              context.tr('transport_available_label'),
                            ),
                          ),
                      ],
                    ),
                    if (job.description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        job.description,
                        style: const TextStyle(
                            fontSize: AppConfig.minReadableTextSize),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.tr('select_application_type'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: UzhavanCard(
                      isSelected: _selectedType == ApplicationType.group,
                      onTap: () => setState(
                          () => _selectedType = ApplicationType.group),
                      child: Column(
                        children: [
                          const Icon(Icons.groups_rounded,
                              size: 40, color: AppColors.iconGreen),
                          const SizedBox(height: 8),
                          Text(
                            context.tr('group_label'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: AppConfig.minReadableTextSize,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: UzhavanCard(
                      isSelected: _selectedType == ApplicationType.individual,
                      onTap: () => setState(
                          () => _selectedType = ApplicationType.individual),
                      child: Column(
                        children: [
                          const Icon(Icons.person_rounded,
                              size: 40, color: AppColors.iconGreen),
                          const SizedBox(height: 8),
                          Text(
                            context.tr('individual_label'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: AppConfig.minReadableTextSize,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (_selectedType == ApplicationType.group) ...[
                const SizedBox(height: 14),
                UzhavanTextField(
                  label: context.tr('group_size_label'),
                  hint: '2',
                  controller: _groupSizeCtrl,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                UzhavanTextField(
                  label: context.tr('group_leader_label'),
                  hint: context.tr('full_name_hint'),
                  controller: _leaderCtrl,
                ),
                const SizedBox(height: 12),
                UzhavanTextField(
                  label: context.tr('group_members_optional'),
                  hint: context.tr('description_hint'),
                  controller: _membersCtrl,
                  maxLines: 2,
                ),
              ],
              if (_selectedType != null) ...[
                const SizedBox(height: 12),
                UzhavanCard(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.primaryGreen,
                    title: Text(
                      context.tr('share_phone_consent'),
                      style: const TextStyle(
                        fontSize: AppConfig.minReadableTextSize,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    value: _sharePhoneConsent,
                    onChanged: (v) => setState(() => _sharePhoneConsent = v),
                  ),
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
              const SizedBox(height: 18),
              UzhavanButton(
                label: context.tr('confirm_apply_btn'),
                icon: Icons.send_rounded,
                isLoading: _submitting,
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

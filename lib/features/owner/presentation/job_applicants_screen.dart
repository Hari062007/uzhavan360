import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/job_post.dart';
import '../../../shared/widgets/uzhavan_button.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../../shared/widgets/uzhavan_empty_state.dart';

/// Owner Applicants Screen (Section 7):
/// Separates applications into Group and Individual, respects contact consent,
/// and supports Accept, Reject, Call, and WhatsApp.
class JobApplicantsScreen extends ConsumerStatefulWidget {
  final JobPost job;

  const JobApplicantsScreen({super.key, required this.job});

  @override
  ConsumerState<JobApplicantsScreen> createState() =>
      _JobApplicantsScreenState();
}

class _JobApplicantsScreenState extends ConsumerState<JobApplicantsScreen> {
  bool _loading = true;
  List<JobApplication> _apps = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _apps = await ref
          .read(jobRepositoryProvider)
          .fetchJobApplicants(widget.job.id);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _respond(JobApplication app, ApplicationStatus decision) async {
    try {
      await ref.read(jobRepositoryProvider).respondToApplication(
            application: app,
            job: widget.job,
            decision: decision,
          );
      await _load();
    } catch (_) {}
  }

  Future<void> _launchCall(String phone) async {
    final uri = Uri.parse('tel:$phone');
    await launchUrl(uri);
  }

  Future<void> _launchWhatsApp(String phone) async {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final uri = Uri.parse('https://wa.me/$digits');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _buildList(List<JobApplication> list) {
    if (list.isEmpty) {
      return UzhavanEmptyState(
        icon: Icons.person_search_outlined,
        message: context.tr('empty_applicants'),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (ctx, i) {
        final app = list[i];
        final isGroup = app.applicationType == ApplicationType.group;
        final canContact =
            app.shareContactConsent && (app.contactPhone?.isNotEmpty ?? false);

        return UzhavanCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isGroup ? Icons.groups : Icons.person,
                    color: AppColors.iconGreen,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isGroup
                          ? '${app.groupLeaderName ?? context.tr('group_label')} (${app.groupSize})'
                          : context.tr('individual_label'),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDarkGreen,
                      ),
                    ),
                  ),
                  Chip(label: Text(app.status.code.toUpperCase())),
                ],
              ),
              if (isGroup &&
                  app.memberDetails != null &&
                  app.memberDetails!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  app.memberDetails!,
                  style: const TextStyle(fontSize: AppConfig.minReadableTextSize),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                canContact
                    ? '${context.tr('phone_label')}: ${app.contactPhone}'
                    : context.tr('contact_hidden_by_privacy'),
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.textSecondaryGrey,
                ),
              ),
              if (canContact) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: UzhavanButton(
                        label: context.tr('call_btn'),
                        icon: Icons.call,
                        isOutlined: true,
                        onPressed: () => _launchCall(app.contactPhone!),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: UzhavanButton(
                        label: context.tr('whatsapp_btn'),
                        icon: Icons.chat_outlined,
                        isOutlined: true,
                        onPressed: () => _launchWhatsApp(app.contactPhone!),
                      ),
                    ),
                  ],
                ),
              ],
              if (app.status == ApplicationStatus.pending) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: UzhavanButton(
                        label: context.tr('accept_btn'),
                        icon: Icons.check,
                        onPressed: () =>
                            _respond(app, ApplicationStatus.accepted),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: UzhavanButton(
                        label: context.tr('reject_btn'),
                        icon: Icons.close,
                        isOutlined: true,
                        onPressed: () =>
                            _respond(app, ApplicationStatus.rejected),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final groupApps =
        _apps.where((a) => a.applicationType == ApplicationType.group).toList();
    final individualApps = _apps
        .where((a) => a.applicationType == ApplicationType.individual)
        .toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.backgroundWhite,
        appBar: AppBar(
          title: Text(context.tr('owner_applicants')),
          bottom: TabBar(
            labelColor: AppColors.primaryGreen,
            indicatorColor: AppColors.primaryGreen,
            labelStyle: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
            tabs: [
              Tab(text: '${context.tr('group_label')} (${groupApps.length})'),
              Tab(
                  text:
                      '${context.tr('individual_label')} (${individualApps.length})'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _buildList(groupApps),
                  _buildList(individualApps),
                ],
              ),
      ),
    );
  }
}

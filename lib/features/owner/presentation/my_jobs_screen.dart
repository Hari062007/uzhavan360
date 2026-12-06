import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/job_post.dart';
import '../../../shared/widgets/uzhavan_button.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../../shared/widgets/uzhavan_empty_state.dart';
import '../../auth/application/auth_controller.dart';
import 'create_job_post_screen.dart';
import 'job_applicants_screen.dart';

class MyJobsScreen extends ConsumerStatefulWidget {
  final bool embedded;
  const MyJobsScreen({super.key, this.embedded = false});

  @override
  ConsumerState<MyJobsScreen> createState() => _MyJobsScreenState();
}

class _MyJobsScreenState extends ConsumerState<MyJobsScreen> {
  bool _loading = true;
  List<JobPost> _jobs = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final uid = ref.read(authControllerProvider).currentUser?.id ??
        ref.read(authRepositoryProvider).currentUserId;
    if (uid != null) {
      try {
        _jobs = await ref.read(jobRepositoryProvider).fetchOwnerJobs(uid);
      } catch (_) {}
    }
    if (mounted) setState(() => _loading = false);
  }

  String _statusLabel(BuildContext context, JobStatus status) {
    switch (status) {
      case JobStatus.open:
        return context.tr('job_status_open');
      case JobStatus.partiallyFilled:
        return context.tr('job_status_partial');
      case JobStatus.full:
        return context.tr('job_status_full');
      case JobStatus.closed:
        return context.tr('job_status_closed');
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : _jobs.isEmpty
            ? UzhavanEmptyState(
                icon: Icons.work_outline_rounded,
                message: context.tr('empty_owner_jobs'),
                actionLabel: context.tr('owner_create_job'),
                onAction: () async {
                  final created = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => const CreateJobPostScreen(),
                    ),
                  );
                  if (created == true) _load();
                },
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _jobs.length,
                  itemBuilder: (ctx, i) {
                    final job = _jobs[i];
                    return UzhavanCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  job.workType,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textDarkGreen,
                                  ),
                                ),
                              ),
                              Chip(
                                backgroundColor: AppColors.backgroundWhite,
                                label: Text(
                                  _statusLabel(context, job.status),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryGreen,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '₹${job.dailyWage.toStringAsFixed(0)}/${context.tr('day_unit')} • ${job.workersHired}/${job.workersNeeded} ${context.tr('hired_label')}',
                            style: const TextStyle(
                              fontSize: AppConfig.minReadableTextSize,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${DateFormat('dd MMM yyyy').format(job.startDate)} • ${job.panchayatLocation}',
                            style: const TextStyle(
                              fontSize: 16,
                              color: AppColors.textSecondaryGrey,
                            ),
                          ),
                          const SizedBox(height: 12),
                          UzhavanButton(
                            label: context.tr('owner_applicants'),
                            icon: Icons.people_outline,
                            isOutlined: true,
                            onPressed: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      JobApplicantsScreen(job: job),
                                ),
                              );
                              _load();
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(title: Text(context.tr('owner_my_jobs'))),
      body: body,
    );
  }
}

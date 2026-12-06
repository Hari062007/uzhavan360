import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/job_post.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../../shared/widgets/uzhavan_empty_state.dart';
import '../../auth/application/auth_controller.dart';
import 'job_detail_screen.dart';

class JobOpportunitiesScreen extends ConsumerStatefulWidget {
  final bool embedded;
  const JobOpportunitiesScreen({super.key, this.embedded = false});

  @override
  ConsumerState<JobOpportunitiesScreen> createState() =>
      _JobOpportunitiesScreenState();
}

class _JobOpportunitiesScreenState
    extends ConsumerState<JobOpportunitiesScreen> {
  bool _loading = true;
  List<JobPost> _jobs = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final user = ref.read(authControllerProvider).currentUser;
    try {
      _jobs = await ref
          .read(jobRepositoryProvider)
          .fetchJobs(taluk: user?.taluk);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : _jobs.isEmpty
            ? UzhavanEmptyState(
                icon: Icons.work_off_outlined,
                message: context.tr('empty_worker_jobs'),
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _jobs.length,
                  itemBuilder: (ctx, i) {
                    final job = _jobs[i];
                    return UzhavanCard(
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => JobDetailScreen(job: job),
                          ),
                        );
                        _load();
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            job.workType,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDarkGreen,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '₹${job.dailyWage.toStringAsFixed(0)}/${context.tr('day_unit')} • ${job.remainingVacancies} ${context.tr('vacancies_left')}',
                            style: const TextStyle(
                              fontSize: AppConfig.minReadableTextSize,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${DateFormat('dd MMM yyyy').format(job.startDate)} • ${job.panchayatLocation}, ${job.taluk}',
                            style: const TextStyle(
                              fontSize: 16,
                              color: AppColors.textSecondaryGrey,
                            ),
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
      appBar: AppBar(title: Text(context.tr('worker_job_opportunities'))),
      body: body,
    );
  }
}

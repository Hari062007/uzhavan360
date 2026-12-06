import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/di/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/job_post.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../../shared/widgets/uzhavan_empty_state.dart';
import '../../auth/application/auth_controller.dart';

class MyApplicationsScreen extends ConsumerStatefulWidget {
  const MyApplicationsScreen({super.key});

  @override
  ConsumerState<MyApplicationsScreen> createState() =>
      _MyApplicationsScreenState();
}

class _MyApplicationsScreenState extends ConsumerState<MyApplicationsScreen> {
  bool _loading = true;
  List<JobApplication> _apps = const [];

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
        _apps = await ref.read(jobRepositoryProvider).fetchMyApplications(uid);
      } catch (_) {}
    }
    if (mounted) setState(() => _loading = false);
  }

  Color _statusColor(ApplicationStatus status) {
    switch (status) {
      case ApplicationStatus.accepted:
        return AppColors.successGreen;
      case ApplicationStatus.rejected:
        return AppColors.errorRed;
      case ApplicationStatus.pending:
        return AppColors.warningAmber;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(title: Text(context.tr('worker_my_applications'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _apps.isEmpty
              ? UzhavanEmptyState(
                  icon: Icons.assignment_outlined,
                  message: context.tr('empty_my_applications'),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _apps.length,
                    itemBuilder: (ctx, i) {
                      final app = _apps[i];
                      return UzhavanCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    app.applicationType == ApplicationType.group
                                        ? '${context.tr('group_label')} (${app.groupSize})'
                                        : context.tr('individual_label'),
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textDarkGreen,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    DateFormat('dd MMM yyyy')
                                        .format(app.appliedAt.toLocal()),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: AppColors.textSecondaryGrey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Chip(
                              backgroundColor: AppColors.backgroundWhite,
                              label: Text(
                                app.status.code.toUpperCase(),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: _statusColor(app.status),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

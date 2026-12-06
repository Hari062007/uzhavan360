import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/community_entities.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../../shared/widgets/uzhavan_empty_state.dart';
import '../../auth/application/auth_controller.dart';

class FreeWorkersBoardScreen extends ConsumerStatefulWidget {
  const FreeWorkersBoardScreen({super.key});

  @override
  ConsumerState<FreeWorkersBoardScreen> createState() =>
      _FreeWorkersBoardScreenState();
}

class _FreeWorkersBoardScreenState
    extends ConsumerState<FreeWorkersBoardScreen> {
  bool _loading = true;
  List<WorkerAvailability> _workers = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final user = ref.read(authControllerProvider).currentUser;
    try {
      _workers = await ref
          .read(workerAvailabilityRepositoryProvider)
          .fetchAvailableWorkers(taluk: user?.taluk);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(title: Text(context.tr('owner_free_workers'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _workers.isEmpty
              ? UzhavanEmptyState(
                  icon: Icons.groups_outlined,
                  message: context.tr('empty_free_workers'),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _workers.length,
                    itemBuilder: (ctx, i) {
                      final w = _workers[i];
                      final range =
                          '${DateFormat('dd MMM').format(w.availableFrom)} - ${DateFormat('dd MMM').format(w.availableTo)}';
                      return UzhavanCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${w.workerName} (${w.isGroup ? '${context.tr('group_label')}: ${w.groupSize}' : context.tr('individual_label')})',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textDarkGreen,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${w.workType} • $range',
                              style: const TextStyle(
                                fontSize: AppConfig.minReadableTextSize,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${w.panchayat}, ${w.taluk}',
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
                ),
    );
  }
}

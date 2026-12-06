import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/crop_price.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../../shared/widgets/uzhavan_empty_state.dart';
import '../../auth/application/auth_controller.dart';

class PriceHistoryScreen extends ConsumerStatefulWidget {
  const PriceHistoryScreen({super.key});

  @override
  ConsumerState<PriceHistoryScreen> createState() => _PriceHistoryScreenState();
}

class _PriceHistoryScreenState extends ConsumerState<PriceHistoryScreen> {
  int _days = 7;
  bool _loading = true;
  List<PriceHistoryEntry> _entries = const [];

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
        _entries = await ref
            .read(cropPriceRepositoryProvider)
            .fetchPriceHistory(traderId: uid, days: _days);
      } catch (_) {}
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(title: Text(context.tr('trader_price_history'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [7, 30].map((d) {
                final selected = _days == d;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text('$d ${context.tr('days_label')}'),
                      selected: selected,
                      selectedColor: AppColors.primaryGreen,
                      labelStyle: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: selected
                            ? AppColors.textOnPrimary
                            : AppColors.textDarkGreen,
                      ),
                      onSelected: (_) {
                        setState(() => _days = d);
                        _load();
                      },
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _entries.isEmpty
                    ? UzhavanEmptyState(
                        icon: Icons.timeline_rounded,
                        message: context.tr('empty_trader_prices'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _entries.length,
                        itemBuilder: (ctx, i) {
                          final e = _entries[i];
                          return UzhavanCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${e.cropName} (${e.unit.code})',
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textDarkGreen,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Q1: ₹${e.quality1Price.toStringAsFixed(0)} | Q2: ₹${e.quality2Price.toStringAsFixed(0)} | Q3: ₹${e.quality3Price.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontSize: AppConfig.minReadableTextSize,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  DateFormat('dd MMM yyyy, hh:mm a')
                                      .format(e.recordedAt.toLocal()),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: AppColors.textSecondaryGrey,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

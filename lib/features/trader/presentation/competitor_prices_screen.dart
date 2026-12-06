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

/// Shows actual prices submitted by OTHER traders in the same Taluk (Section 6).
class CompetitorPricesScreen extends ConsumerStatefulWidget {
  final bool embedded;
  const CompetitorPricesScreen({super.key, this.embedded = false});

  @override
  ConsumerState<CompetitorPricesScreen> createState() =>
      _CompetitorPricesScreenState();
}

class _CompetitorPricesScreenState
    extends ConsumerState<CompetitorPricesScreen> {
  bool _loading = true;
  List<CropPrice> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final user = ref.read(authControllerProvider).currentUser;
    if (user != null && user.taluk.isNotEmpty) {
      try {
        _items = await ref
            .read(cropPriceRepositoryProvider)
            .fetchCompetitorPrices(taluk: user.taluk, excludeTraderId: user.id);
      } catch (_) {}
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : _items.isEmpty
            ? UzhavanEmptyState(
                icon: Icons.storefront_outlined,
                message: context.tr('empty_market_prices'),
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _items.length,
                  itemBuilder: (ctx, i) {
                    final item = _items[i];
                    return UzhavanCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.cropName} (${item.unit.code})',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDarkGreen,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${item.traderName} • ${item.panchayat}',
                            style: const TextStyle(
                              fontSize: 16,
                              color: AppColors.textSecondaryGrey,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Q1: ₹${item.quality1Price.toStringAsFixed(0)} | Q2: ₹${item.quality2Price.toStringAsFixed(0)} | Q3: ₹${item.quality3Price.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: AppConfig.minReadableTextSize,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('dd MMM, hh:mm a')
                                .format(item.updatedAt.toLocal()),
                            style: const TextStyle(fontSize: 15),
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
      appBar: AppBar(title: Text(context.tr('trader_competitor_prices'))),
      body: body,
    );
  }
}

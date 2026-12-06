import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/crop_price.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../../shared/widgets/uzhavan_empty_state.dart';
import '../../auth/application/auth_controller.dart';
import 'add_crop_price_screen.dart';

class MyPricesScreen extends ConsumerStatefulWidget {
  final bool embedded;
  const MyPricesScreen({super.key, this.embedded = false});

  @override
  ConsumerState<MyPricesScreen> createState() => _MyPricesScreenState();
}

class _MyPricesScreenState extends ConsumerState<MyPricesScreen> {
  bool _loading = true;
  List<CropPrice> _prices = const [];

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
        _prices = await ref.read(cropPriceRepositoryProvider).fetchMyPrices(uid);
      } catch (_) {}
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _deletePrice(CropPrice item) async {
    try {
      await ref.read(cropPriceRepositoryProvider).deleteCropPrice(item.id);
      await _load();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : _prices.isEmpty
            ? UzhavanEmptyState(
                icon: Icons.currency_rupee_rounded,
                message: context.tr('empty_trader_prices'),
                actionLabel: context.tr('trader_add_price'),
                onAction: () async {
                  final saved = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => const AddCropPriceScreen(),
                    ),
                  );
                  if (saved == true) _load();
                },
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _prices.length,
                  itemBuilder: (ctx, i) {
                    final item = _prices[i];
                    final formattedTime =
                        DateFormat('dd MMM, hh:mm a').format(item.updatedAt.toLocal());
                    return UzhavanCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${item.cropName} (${item.unit.code})',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textDarkGreen,
                                  ),
                                ),
                              ),
                              if (item.isStale)
                                Chip(
                                  backgroundColor: AppColors.warningBg,
                                  label: Text(
                                    context.tr('stale_price_badge'),
                                    style: const TextStyle(
                                      color: AppColors.warningAmber,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Q1: ₹${item.quality1Price.toStringAsFixed(0)}  |  Q2: ₹${item.quality2Price.toStringAsFixed(0)}  |  Q3: ₹${item.quality3Price.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: AppConfig.minReadableTextSize,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${context.tr('updated_label')}: $formattedTime',
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppColors.textSecondaryGrey,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                tooltip: context.tr('voice_assistant_label'),
                                icon: const Icon(Icons.volume_up_rounded),
                                onPressed: () => VoiceService.instance.speak(
                                  '${item.cropName} Q1 ${item.quality1Price}, Q2 ${item.quality2Price}, Q3 ${item.quality3Price}',
                                ),
                              ),
                              IconButton(
                                tooltip: context.tr('edit_btn'),
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () async {
                                  final updated = await Navigator.of(context)
                                      .push<bool>(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          AddCropPriceScreen(editingPrice: item),
                                    ),
                                  );
                                  if (updated == true) _load();
                                },
                              ),
                              IconButton(
                                tooltip: context.tr('delete_btn'),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: AppColors.errorRed,
                                ),
                                onPressed: () => _deletePrice(item),
                              ),
                            ],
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
      appBar: AppBar(title: Text(context.tr('trader_my_prices'))),
      floatingActionButton: FloatingVoiceButton(
        screenVoicePrompt: context.tr('trader_my_prices'),
      ),
      body: body,
    );
  }
}

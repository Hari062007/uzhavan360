import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/config/app_config.dart';
import '../../../core/di/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/crop_price.dart';
import '../../../domain/models/location_node.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/searchable_dropdown_field.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../../shared/widgets/uzhavan_empty_state.dart';
import '../../auth/application/auth_controller.dart';

/// Shared Read-Only Market Prices Screen for BOTH Land Owners and Workers
/// (Sections 7, 8, and 9):
/// Select Taluk -> Optional Panchayat -> Available Traders -> Select Trader -> Crop Prices.
class SharedMarketPricesScreen extends ConsumerStatefulWidget {
  final bool embedded;
  const SharedMarketPricesScreen({super.key, this.embedded = false});

  @override
  ConsumerState<SharedMarketPricesScreen> createState() =>
      _SharedMarketPricesScreenState();
}

class _SharedMarketPricesScreenState
    extends ConsumerState<SharedMarketPricesScreen> {
  bool _loading = true;
  List<LocationNode> _locations = const [];
  String? _selectedTaluk;
  String? _selectedPanchayat;
  List<CropPrice> _prices = const [];
  String? _selectedTraderId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initLoad());
  }

  Future<void> _initLoad() async {
    final user = ref.read(authControllerProvider).currentUser;
    _locations =
        await ref.read(locationRepositoryProvider).fetchVerifiedLocations();
    if (user != null && user.taluk.isNotEmpty) {
      _selectedTaluk = user.taluk;
    }
    await _loadPrices();
  }

  Future<void> _loadPrices() async {
    setState(() {
      _loading = true;
      _selectedTraderId = null;
    });
    try {
      _prices = await ref.read(cropPriceRepositoryProvider).fetchTraderPrices(
            taluk: _selectedTaluk,
            panchayat: _selectedPanchayat,
          );
    } catch (_) {
      _prices = const [];
    }
    if (mounted) setState(() => _loading = false);
  }

  List<String> get _taluks =>
      _locations.map((e) => e.taluk).where((e) => e.isNotEmpty).toSet().toList()
        ..sort();

  List<String> get _panchayats => _locations
      .where((e) => _selectedTaluk == null || e.taluk == _selectedTaluk)
      .map((e) => e.panchayatVillage)
      .where((e) => e.isNotEmpty)
      .toSet()
      .toList()
    ..sort();

  Map<String, List<CropPrice>> get _tradersGrouped {
    final map = <String, List<CropPrice>>{};
    for (final p in _prices) {
      map.putIfAbsent(p.traderId, () => []).add(p);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _tradersGrouped;
    final selectedTraderCrops =
        _selectedTraderId != null ? (grouped[_selectedTraderId] ?? const []) : const <CropPrice>[];

    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: SearchableDropdownField<String>(
                  label: context.tr('taluk_label'),
                  hint: context.tr('all_taluks_hint'),
                  value: _selectedTaluk,
                  items: _taluks,
                  itemLabel: (v) => v,
                  onSelected: (val) {
                    setState(() {
                      _selectedTaluk = val;
                      _selectedPanchayat = null;
                    });
                    _loadPrices();
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SearchableDropdownField<String>(
                  label: context.tr('panchayat_optional_label'),
                  hint: context.tr('all_panchayats_hint'),
                  value: _selectedPanchayat,
                  items: _panchayats,
                  itemLabel: (v) => v,
                  enabled: _panchayats.isNotEmpty,
                  onSelected: (val) {
                    setState(() => _selectedPanchayat = val);
                    _loadPrices();
                  },
                ),
              ),
            ],
          ),
        ),
        if (_selectedTraderId != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.arrow_back, color: AppColors.primaryGreen),
                label: Text(
                  context.tr('all_traders_btn'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryGreen,
                  ),
                ),
                onPressed: () => setState(() => _selectedTraderId = null),
              ),
            ),
          ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : grouped.isEmpty
                  ? UzhavanEmptyState(
                      icon: Icons.store_mall_directory_outlined,
                      message: context.tr('empty_market_prices'),
                    )
                  : _selectedTraderId == null
                      ? ListView(
                          padding: const EdgeInsets.all(16),
                          children: grouped.entries.map((entry) {
                            final first = entry.value.first;
                            return UzhavanCard(
                              onTap: () =>
                                  setState(() => _selectedTraderId = entry.key),
                              child: Row(
                                children: [
                                  const CircleAvatar(
                                    radius: 24,
                                    backgroundColor: AppColors.primaryGreen,
                                    child: Icon(
                                      Icons.storefront,
                                      color: AppColors.textOnPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          first.traderName.isNotEmpty
                                              ? first.traderName
                                              : context.tr('role_trader'),
                                          style: const TextStyle(
                                            fontSize: 19,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textDarkGreen,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${first.panchayat}, ${first.taluk} • ${entry.value.length} ${context.tr('crops_count_label')}',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            color: AppColors.textSecondaryGrey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right_rounded),
                                ],
                              ),
                            );
                          }).toList(),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: selectedTraderCrops.length,
                          itemBuilder: (ctx, i) {
                            final crop = selectedTraderCrops[i];
                            final updatedStr = DateFormat('dd MMM yyyy, hh:mm a')
                                .format(crop.updatedAt.toLocal());
                            return UzhavanCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${crop.cropName} (${crop.unit.code})',
                                          style: const TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textDarkGreen,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip:
                                            context.tr('voice_assistant_label'),
                                        icon: const Icon(Icons.volume_up_rounded),
                                        onPressed: () => VoiceService.instance
                                            .speak(
                                                '${crop.cropName} Q1 ${crop.quality1Price}, Q2 ${crop.quality2Price}, Q3 ${crop.quality3Price}'),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${context.tr('quality_1_price')}: ₹${crop.quality1Price.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontSize: AppConfig.minReadableTextSize,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${context.tr('quality_2_price')}: ₹${crop.quality2Price.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontSize: AppConfig.minReadableTextSize,
                                    ),
                                  ),
                                  Text(
                                    '${context.tr('quality_3_price')}: ₹${crop.quality3Price.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontSize: AppConfig.minReadableTextSize,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    '${context.tr('updated_label')}: $updatedStr',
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
    );

    if (widget.embedded) return content;

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(title: Text(context.tr('worker_market_prices'))),
      floatingActionButton: FloatingVoiceButton(
        screenVoicePrompt: context.tr('worker_market_prices'),
      ),
      body: content,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import 'add_crop_price_screen.dart';
import 'competitor_prices_screen.dart';
import 'my_prices_screen.dart';
import 'price_history_screen.dart';

/// Trader Dashboard (Strictly 4 primary dashboard cards per Section 3 & 6).
class TraderDashboard extends ConsumerWidget {
  const TraderDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = [
      (
        title: context.tr('trader_add_price'),
        icon: Icons.add_business_rounded,
        screen: const AddCropPriceScreen(),
      ),
      (
        title: context.tr('trader_my_prices'),
        icon: Icons.price_change_outlined,
        screen: const MyPricesScreen(),
      ),
      (
        title: context.tr('trader_price_history'),
        icon: Icons.timeline_rounded,
        screen: const PriceHistoryScreen(),
      ),
      (
        title: context.tr('trader_competitor_prices'),
        icon: Icons.compare_arrows_rounded,
        screen: const CompetitorPricesScreen(),
      ),
    ];

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.08,
      ),
      itemCount: cards.length,
      itemBuilder: (ctx, i) {
        final item = cards[i];
        return UzhavanCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => item.screen),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, size: 48, color: AppColors.iconGreen),
              const SizedBox(height: 14),
              Text(
                item.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: AppConfig.minReadableTextSize,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDarkGreen,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

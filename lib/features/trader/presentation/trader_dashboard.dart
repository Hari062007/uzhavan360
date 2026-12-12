import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/profile_avatar_widget.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../auth/application/auth_controller.dart';
import 'add_crop_price_screen.dart';
import 'competitor_prices_screen.dart';
import 'my_prices_screen.dart';
import 'price_history_screen.dart';
import 'trader_setup_screen.dart';

/// Modern Icon-Based Trader Dashboard (Strictly 4 primary action cards + Trader Profile banner).
class TraderDashboard extends ConsumerWidget {
  const TraderDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).currentUser;

    final cards = [
      (
        title: context.tr('trader_add_price'),
        icon: Icons.add_business_rounded,
        screen: const AddCropPriceScreen(),
      ),
      (
        title: context.tr('trader_my_prices'),
        icon: Icons.price_change_rounded,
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

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        UzhavanCard(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const TraderSetupScreen()),
          ),
          child: Row(
            children: [
              ProfileAvatarWidget(
                avatarUrl: user?.avatarUrl,
                radius: 26,
                fallbackIcon: Icons.storefront_rounded,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('trader_setup_title'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDarkGreen,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr('trader_setup_banner_sub'),
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondaryGrey,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.tune_rounded, color: AppColors.primaryGreen),
            ],
          ),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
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
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: AppColors.backgroundWhite,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      item.icon,
                      size: 36,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 12),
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
        ),
      ],
    );
  }
}

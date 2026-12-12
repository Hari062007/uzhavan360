import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../market/presentation/shared_market_prices_screen.dart';
import 'create_job_post_screen.dart';
import 'free_workers_board_screen.dart';
import 'my_jobs_screen.dart';

/// Modern Icon-Based Land Owner Dashboard (Strictly 4 primary cards).
class OwnerDashboard extends ConsumerWidget {
  const OwnerDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = [
      (
        title: context.tr('owner_trader_prices'),
        icon: Icons.storefront_rounded,
        screen: const SharedMarketPricesScreen(),
      ),
      (
        title: context.tr('owner_create_job'),
        icon: Icons.post_add_rounded,
        screen: const CreateJobPostScreen(),
      ),
      (
        title: context.tr('owner_my_jobs'),
        icon: Icons.work_history_rounded,
        screen: const MyJobsScreen(),
      ),
      (
        title: context.tr('owner_free_workers'),
        icon: Icons.groups_rounded,
        screen: const FreeWorkersBoardScreen(),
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
              Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: AppColors.backgroundWhite,
                  shape: BoxShape.circle,
                ),
                child: Icon(item.icon, size: 36, color: AppColors.primaryGreen),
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
    );
  }
}

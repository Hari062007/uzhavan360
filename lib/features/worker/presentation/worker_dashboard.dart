import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/uzhavan_card.dart';
import '../../market/presentation/shared_market_prices_screen.dart';
import 'im_free_screen.dart';
import 'job_opportunities_screen.dart';
import 'my_applications_screen.dart';

/// Worker Dashboard (Strictly 4 primary cards per Section 3 & 8).
class WorkerDashboard extends ConsumerWidget {
  const WorkerDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = [
      (
        title: context.tr('worker_market_prices'),
        icon: Icons.storefront_rounded,
        screen: const SharedMarketPricesScreen(),
      ),
      (
        title: context.tr('worker_job_opportunities'),
        icon: Icons.work_outline_rounded,
        screen: const JobOpportunitiesScreen(),
      ),
      (
        title: context.tr('worker_im_free'),
        icon: Icons.event_available_rounded,
        screen: const ImFreeScreen(),
      ),
      (
        title: context.tr('worker_my_applications'),
        icon: Icons.assignment_turned_in_outlined,
        screen: const MyApplicationsScreen(),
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

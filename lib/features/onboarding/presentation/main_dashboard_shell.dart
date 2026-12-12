import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/user_role.dart';
import '../../../services/voice/voice_service.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/profile_avatar_widget.dart';
import '../../auth/application/auth_controller.dart';
import '../../market/presentation/shared_market_prices_screen.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../owner/presentation/my_jobs_screen.dart';
import '../../owner/presentation/owner_dashboard.dart';
import '../../trader/presentation/competitor_prices_screen.dart';
import '../../trader/presentation/my_prices_screen.dart';
import '../../trader/presentation/trader_dashboard.dart';
import '../../worker/presentation/job_opportunities_screen.dart';
import '../../worker/presentation/worker_dashboard.dart';
import 'profile_screen.dart';

/// Unified Multi-Role Dashboard Shell (Sections 3, 4, 5, 10):
/// - Displays enabled roles for instant switching without re-login.
/// - Hosts Role Home (max 4 primary cards), Prices, Jobs, and Shared Profile.
/// - Includes Notifications bell & Voice Navigation commands.
class MainDashboardShell extends ConsumerStatefulWidget {
  const MainDashboardShell({super.key});

  @override
  ConsumerState<MainDashboardShell> createState() =>
      _MainDashboardShellState();
}

class _MainDashboardShellState extends ConsumerState<MainDashboardShell> {
  int _tabIndex = 0;

  void _handleVoiceCommand(String spoken) {
    final lower = spoken.toLowerCase();
    if (lower.contains('விலை') || lower.contains('price') || lower.contains('market')) {
      setState(() => _tabIndex = 1);
    } else if (lower.contains('வேலை') || lower.contains('job') || lower.contains('work')) {
      setState(() => _tabIndex = 2);
    } else if (lower.contains('சுயவிவரம்') || lower.contains('profile')) {
      setState(() => _tabIndex = 3);
    } else if (lower.contains('முகப்பு') || lower.contains('home')) {
      setState(() => _tabIndex = 0);
    }
  }

  Widget _buildBody(UserRole role) {
    switch (_tabIndex) {
      case 0:
        switch (role) {
          case UserRole.trader:
            return const TraderDashboard();
          case UserRole.owner:
            return const OwnerDashboard();
          case UserRole.worker:
            return const WorkerDashboard();
        }
      case 1:
        if (role == UserRole.trader) {
          return const MyPricesScreen(embedded: true);
        }
        return const SharedMarketPricesScreen(embedded: true);
      case 2:
        switch (role) {
          case UserRole.trader:
            return const CompetitorPricesScreen(embedded: true);
          case UserRole.owner:
            return const MyJobsScreen(embedded: true);
          case UserRole.worker:
            return const JobOpportunitiesScreen(embedded: true);
        }
      case 3:
      default:
        return const ProfileScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).currentUser;
    final roles = (user != null && user.roles.isNotEmpty)
        ? user.roles
        : const [UserRole.worker];
    final activeRole =
        user != null && roles.contains(user.activeRole) ? user.activeRole : roles.first;

    final voicePrompt =
        '${context.tr(activeRole.translationKey)} ${context.tr('nav_home')}';

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset(
            'assets/images/uzhavan360_logo.jpg',
            fit: BoxFit.contain,
          ),
        ),
        title: const Text(AppConfig.appName),
        actions: [
          IconButton(
            tooltip: context.tr('voice_assistant_label'),
            icon: const Icon(Icons.volume_up_rounded),
            onPressed: () => VoiceService.instance.speak(voicePrompt),
          ),
          IconButton(
            tooltip: context.tr('notifications_title'),
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const NotificationsScreen(),
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10, left: 4),
            child: GestureDetector(
              onTap: () => setState(() => _tabIndex = 3),
              child: ProfileAvatarWidget(
                avatarUrl: user?.avatarUrl,
                radius: 18,
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingVoiceButton(
        screenVoicePrompt: voicePrompt,
        onVoiceCommand: _handleVoiceCommand,
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (roles.length > 1)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: roles.map((role) {
                    final selected = activeRole == role;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: SizedBox(
                          height: AppConfig.minTouchTargetSize,
                          child: ChoiceChip(
                            avatar: Icon(
                              switch (role) {
                                UserRole.trader => Icons.storefront_rounded,
                                UserRole.owner => Icons.agriculture_rounded,
                                UserRole.worker => Icons.engineering_rounded,
                              },
                              size: 20,
                              color: selected
                                  ? AppColors.textOnPrimary
                                  : AppColors.primaryGreen,
                            ),
                            label: Text(
                              context.tr(role.translationKey),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: selected
                                    ? AppColors.textOnPrimary
                                    : AppColors.textDarkGreen,
                              ),
                            ),
                            selected: selected,
                            selectedColor: AppColors.primaryGreen,
                            backgroundColor: AppColors.cardLightGreen,
                            onSelected: (_) => ref
                                .read(authControllerProvider.notifier)
                                .switchActiveRole(role),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            Expanded(child: _buildBody(activeRole)),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabIndex,
        onTap: (idx) => setState(() => _tabIndex = idx),
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_rounded, size: 28),
            label: context.tr('nav_home'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.currency_rupee_rounded, size: 28),
            label: context.tr('nav_prices'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.work_outline_rounded, size: 28),
            label: context.tr('nav_jobs'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person_outline_rounded, size: 28),
            label: context.tr('nav_profile'),
          ),
        ],
      ),
    );
  }
}

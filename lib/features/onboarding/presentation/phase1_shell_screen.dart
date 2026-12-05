import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/user_role.dart';
import '../../../shared/widgets/floating_voice_button.dart';
import '../../../shared/widgets/uzhavan_empty_state.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/presentation/login_screen.dart';
import 'language_selection_screen.dart';

/// Phase 1 Navigation & Empty-State Shell verifying:
/// - Clean Material 3 Green/White/Light-Green design system
/// - Strictly 3 citizen roles (Trader, Owner, Worker)
/// - Zero inbuilt sample business data (strict empty states)
/// - Bottom navigation with clear labels & Floating Voice Assistant button
class Phase1ShellScreen extends ConsumerStatefulWidget {
  const Phase1ShellScreen({super.key});

  @override
  ConsumerState<Phase1ShellScreen> createState() => _Phase1ShellScreenState();
}

class _Phase1ShellScreenState extends ConsumerState<Phase1ShellScreen> {
  int _selectedTabIndex = 0;
  UserRole _previewRole = UserRole.worker;

  String _emptyMessageForTab(BuildContext context) {
    if (_selectedTabIndex == 1) {
      return _previewRole == UserRole.trader
          ? context.tr('empty_trader_prices')
          : context.tr('empty_market_prices');
    }
    if (_selectedTabIndex == 2) {
      return _previewRole == UserRole.owner
          ? context.tr('empty_owner_jobs')
          : context.tr('empty_worker_jobs');
    }
    switch (_previewRole) {
      case UserRole.trader:
        return context.tr('empty_trader_prices');
      case UserRole.owner:
        return context.tr('empty_owner_jobs');
      case UserRole.worker:
        return context.tr('empty_worker_jobs');
    }
  }

  @override
  Widget build(BuildContext context) {
    final emptyMsg = _emptyMessageForTab(context);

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
            tooltip: context.tr('change_language'),
            icon: const Icon(Icons.translate_rounded),
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => const LanguageSelectionScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: context.tr('logout_btn'),
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await ref.read(authControllerProvider.notifier).signOut();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingVoiceButton(screenVoicePrompt: emptyMsg),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: UserRole.values.map((role) {
                  final selected = _previewRole == role;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: SizedBox(
                        height: AppConfig.minTouchTargetSize,
                        child: ChoiceChip(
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
                          onSelected: (_) => setState(() => _previewRole = role),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: UzhavanEmptyState(
                icon: _selectedTabIndex == 1
                    ? Icons.storefront_outlined
                    : Icons.agriculture_outlined,
                message: emptyMsg,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTabIndex,
        onTap: (index) => setState(() => _selectedTabIndex = index),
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

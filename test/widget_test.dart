import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uzhavan360/app.dart';
import 'package:uzhavan360/core/config/app_config.dart';
import 'package:uzhavan360/core/config/supabase_config.dart';
import 'package:uzhavan360/core/localization/locale_provider.dart';
import 'package:uzhavan360/core/localization/supported_languages.dart';
import 'package:uzhavan360/core/theme/app_colors.dart';
import 'package:uzhavan360/data/repositories/crop_price_repository.dart';
import 'package:uzhavan360/data/repositories/job_repository.dart';
import 'package:uzhavan360/data/repositories/location_repository.dart';
import 'package:uzhavan360/data/repositories/worker_availability_repository.dart';
import 'package:uzhavan360/domain/models/user_role.dart';
import 'package:uzhavan360/features/onboarding/presentation/language_selection_screen.dart';
import 'package:uzhavan360/features/onboarding/presentation/phase1_shell_screen.dart';
import 'package:uzhavan360/services/backend/supabase_backend_service.dart';
import 'package:uzhavan360/services/database/local_storage_service.dart';
import 'package:uzhavan360/shared/widgets/floating_voice_button.dart';
import 'package:uzhavan360/shared/widgets/uzhavan_button.dart';
import 'package:uzhavan360/shared/widgets/uzhavan_empty_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await LocalStorageService.instance.init(initializeHive: false);
  });

  group('Phase 1: Core Config, Design System & Rules', () {
    test('Supports strictly 3 citizen roles (Trader, Owner, Worker)', () {
      expect(UserRole.values.length, equals(3));
      expect(
        UserRole.values,
        containsAll([UserRole.trader, UserRole.owner, UserRole.worker]),
      );
    });

    test('Enforces senior-friendly accessibility minimums and green/white palette', () {
      expect(AppConfig.minTouchTargetSize, greaterThanOrEqualTo(56.0));
      expect(AppConfig.minReadableTextSize, greaterThanOrEqualTo(18.0));
      expect(AppColors.backgroundWhite, equals(const Color(0xFFFFFFFF)));
      expect(AppColors.cardLightGreen, equals(const Color(0xFFE8F5E9)));
    });

    test('Supports all 6 required languages with Tamil as default', () {
      expect(LocalStorageService.instance.getLanguageCode(), equals('ta'));
      expect(
        SupportedLanguages.all.map((e) => e.code).toList(),
        equals(['ta', 'en', 'te', 'kn', 'ml', 'hi']),
      );
    });

    test('Supabase configuration is active without throwing', () {
      expect(SupabaseConfig.isConfigured, isTrue);
    });

    test('Repositories contain zero inbuilt business or location data', () async {
      final backend = SupabaseBackendService.instance;
      expect(await CropPriceRepository(backend).fetchTraderPrices(), isEmpty);
      expect(await JobRepository(backend).fetchJobs(), isEmpty);
      expect(await LocationRepository(backend).fetchLocations(), isEmpty);
      expect(
        await WorkerAvailabilityRepository(backend).fetchAvailableWorkers(),
        isEmpty,
      );
    });
  });

  group('Phase 1: UI Widgets & Localization Smoke Tests', () {
    testWidgets('Uzhavan360App builds with Riverpod ProviderScope and Language Selection', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: Uzhavan360App(homeOverride: LanguageSelectionScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('தமிழ்'), findsOneWidget);
      expect(find.text('English'), findsAtLeastNWidgets(1));
      expect(find.text('తెలుగు'), findsOneWidget);
      expect(find.text('ಕನ್ನಡ'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('മലയാളം'), 200);
      expect(find.text('മലയാളം'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('हिन्दी'), 200);
      expect(find.text('हिन्दी'), findsOneWidget);
      expect(find.byType(FloatingVoiceButton), findsOneWidget);
    });

    testWidgets('Phase1ShellScreen renders Tamil empty states with zero dummy data', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: Uzhavan360App(homeOverride: Phase1ShellScreen()),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpAndSettle();

      expect(find.byType(UzhavanEmptyState), findsOneWidget);
      expect(find.text('தற்போது வேலை வாய்ப்புகள் இல்லை.'), findsOneWidget);

      await tester.tap(find.text('வியாபாரி'));
      await tester.pumpAndSettle();
      expect(find.text('இன்னும் விலை பதிவு செய்யவில்லை.'), findsOneWidget);

      await tester.tap(find.text('நில உரிமையாளர்'));
      await tester.pumpAndSettle();
      expect(find.text('இன்னும் வேலை பதிவு செய்யவில்லை.'), findsOneWidget);
    });

    testWidgets('LocaleNotifier switches language cleanly from Tamil to English', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(localeProvider).languageCode, equals('ta'));
      await container.read(localeProvider.notifier).setLanguage('en');
      expect(container.read(localeProvider).languageCode, equals('en'));
    });

    testWidgets('UzhavanButton maintains >= 56dp height and handles tap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UzhavanButton(
              label: 'தொடரவும்',
              onPressed: () => tapped = true,
            ),
          ),
        ),
      );

      final size = tester.getSize(find.byType(UzhavanButton));
      expect(size.height, greaterThanOrEqualTo(56.0));
      await tester.tap(find.byType(UzhavanButton));
      expect(tapped, isTrue);
    });
  });
}

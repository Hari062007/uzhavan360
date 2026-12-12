import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uzhavan360/app.dart';
import 'package:uzhavan360/core/di/app_providers.dart';
import 'package:uzhavan360/core/errors/app_failure.dart';
import 'package:uzhavan360/data/repositories/crop_price_repository.dart';
import 'package:uzhavan360/data/repositories/job_repository.dart';
import 'package:uzhavan360/data/repositories/location_repository.dart';
import 'package:uzhavan360/data/repositories/worker_availability_repository.dart';
import 'package:uzhavan360/domain/models/app_user.dart';
import 'package:uzhavan360/domain/models/crop_price.dart';
import 'package:uzhavan360/domain/models/job_post.dart';
import 'package:uzhavan360/domain/models/user_role.dart';
import 'package:uzhavan360/features/location/application/location_controller.dart';
import 'package:uzhavan360/features/market/presentation/shared_market_prices_screen.dart';
import 'package:uzhavan360/features/onboarding/presentation/main_dashboard_shell.dart';
import 'package:uzhavan360/features/owner/presentation/job_applicants_screen.dart';
import 'package:uzhavan360/features/trader/presentation/add_crop_price_screen.dart';
import 'package:uzhavan360/features/trader/presentation/trader_dashboard.dart';
import 'package:uzhavan360/features/auth/application/auth_controller.dart';
import 'package:uzhavan360/data/repositories/auth_repository.dart';
import 'package:uzhavan360/services/backend/backend_service.dart';
import 'package:uzhavan360/services/database/local_storage_service.dart';
import 'package:uzhavan360/shared/widgets/profile_avatar_widget.dart';

class _InMemoryBackendService implements BackendService {
  final Map<String, List<Map<String, dynamic>>> tables = {
    'locations': [],
    'crop_prices': [],
    'price_history': [],
    'trader_crops': [],
    'trader_profiles': [],
    'jobs': [],
    'groups': [],
    'job_applications': [],
    'worker_availability': [],
    'notifications': [],
    'users': [],
    'user_roles': [],
  };

  int _idSeq = 1;

  @override
  bool get isConfigured => true;

  @override
  bool get isInitialized => true;

  @override
  String? get currentUserId => 'test-user-1';

  @override
  String? get currentUserEmail => 'test@gmail.com';

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> checkServerReachable() async => true;

  @override
  Future<List<Map<String, dynamic>>> fetchTable(
    String table, {
    Map<String, dynamic>? equalsFilters,
    String? orderBy,
    bool ascending = false,
    int? limit,
  }) async {
    var list = List<Map<String, dynamic>>.from(tables[table] ?? const []);
    if (equalsFilters != null) {
      list = list.where((row) {
        return equalsFilters.entries.every((e) => row[e.key] == e.value);
      }).toList();
    }
    if (limit != null && list.length > limit) {
      list = list.take(limit).toList();
    }
    return list;
  }

  @override
  Future<Map<String, dynamic>?> fetchSingle(
    String table, {
    required String column,
    required dynamic value,
  }) async {
    final rows = tables[table] ?? const [];
    for (final r in rows) {
      if (r[column] == value) return r;
    }
    return null;
  }

  @override
  Future<Map<String, dynamic>> insertRow(
    String table,
    Map<String, dynamic> data,
  ) async {
    final row = Map<String, dynamic>.from(data);
    row['id'] ??= '$table-${_idSeq++}';
    row['created_at'] ??= DateTime.now().toUtc().toIso8601String();
    row['updated_at'] ??= DateTime.now().toUtc().toIso8601String();
    if (table == 'job_applications') {
      row['applied_at'] ??= DateTime.now().toUtc().toIso8601String();
    }
    if (table == 'price_history') {
      row['recorded_at'] ??= DateTime.now().toUtc().toIso8601String();
    }
    tables.putIfAbsent(table, () => []).add(row);
    return row;
  }

  @override
  Future<Map<String, dynamic>> updateRow(
    String table, {
    required String idColumn,
    required dynamic idValue,
    required Map<String, dynamic> data,
  }) async {
    final rows = tables[table] ?? [];
    for (final r in rows) {
      if (r[idColumn] == idValue) {
        r.addAll(data);
        return r;
      }
    }
    throw StateError('Row not found in $table');
  }

  @override
  Future<void> deleteRow(
    String table, {
    required String idColumn,
    required dynamic idValue,
  }) async {
    tables[table]?.removeWhere((r) => r[idColumn] == idValue);
  }

  @override
  Future<String> uploadFile({
    required String bucket,
    required String path,
    required Uint8List bytes,
    String? contentType,
  }) async =>
      'https://example.com/$path';
}

class _StubAuthController extends AuthController {
  _StubAuthController(AppUser user, AuthRepository repo)
      : super(repo, listenToAuthChanges: false) {
    state = AuthState(
      status: AuthFlowStatus.authenticated,
      currentUser: user,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _InMemoryBackendService backend;

  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await LocalStorageService.instance.init(initializeHive: false);
    backend = _InMemoryBackendService();
  });

  group('Phase 3: LGD Location Master Integration', () {
    test('Validates Idaiseval & Villiseri from verified LGD DB rows under Kovilpatti', () async {
      backend.tables['locations']!.addAll([
        {
          'id': 'loc-1',
          'lgd_code': '231882',
          'country': 'India',
          'state': 'Tamil Nadu',
          'district': 'Thoothukkudi',
          'taluk': 'Kovilpatti',
          'panchayat_village': 'Idaiseval',
          'pincode': '628716',
          'is_verified_lgd': true,
        },
        {
          'id': 'loc-2',
          'lgd_code': '231913',
          'country': 'India',
          'state': 'Tamil Nadu',
          'district': 'Thoothukkudi',
          'taluk': 'Kovilpatti',
          'panchayat_village': 'Villiseri',
          'pincode': '628716',
          'is_verified_lgd': true,
        },
        {
          'id': 'loc-unverified',
          'lgd_code': '999999',
          'country': 'India',
          'state': 'Tamil Nadu',
          'district': 'Thoothukkudi',
          'taluk': 'Kovilpatti',
          'panchayat_village': 'FakeEntry',
          'is_verified_lgd': false,
        },
      ]);

      final locCtrl = LocationController(LocationRepository(backend));
      await locCtrl.loadLocations();
      locCtrl.selectDistrict('Thoothukkudi');
      locCtrl.selectTaluk('Kovilpatti');

      final names = locCtrl.state.panchayats.map((e) => e.panchayatVillage).toList();
      expect(names, equals(['Idaiseval', 'Villiseri']));
      expect(names, isNot(contains('FakeEntry')));
    });
  });

  group('Phase 5 & 8: Trader Prices & Shared Owner/Worker Visibility', () {
    test('Trader submits 3-tier price, writes history, detects stale >24h, and Owner/Worker read same data', () async {
      final priceRepo = CropPriceRepository(backend);

      // Initially empty
      expect(await priceRepo.fetchTraderPrices(taluk: 'Kovilpatti'), isEmpty);

      final saved = await priceRepo.saveCropPrice(
        traderId: 'trader-1',
        traderName: 'Velu Traders',
        cropName: 'Chilli',
        unit: CropUnit.quintal,
        quality1Price: 18500,
        quality2Price: 16200,
        quality3Price: 14000,
        district: 'Thoothukkudi',
        taluk: 'Kovilpatti',
        panchayat: 'Idaiseval',
      );

      expect(saved.isStale, isFalse);

      // Verify price_history entry recorded
      final history = await priceRepo.fetchPriceHistory(
        traderId: 'trader-1',
        days: 7,
      );
      expect(history.length, equals(1));
      expect(history.first.cropName, equals('Chilli'));

      // Verify dynamic crop suggestions use only registered entries
      final suggestions = await priceRepo.fetchUserEnteredCropSuggestions();
      expect(suggestions, equals(['Chilli']));

      // Verify Owner & Worker read-only market query returns the exact same record
      final marketPrices = await priceRepo.fetchTraderPrices(
        taluk: 'Kovilpatti',
        panchayat: 'Idaiseval',
      );
      expect(marketPrices.length, equals(1));
      expect(marketPrices.first.quality1Price, equals(18500));

      // Verify >24h stale detection
      final stale = CropPrice(
        id: 'old-1',
        traderId: 'trader-1',
        traderName: 'Velu Traders',
        cropName: 'Cotton',
        unit: CropUnit.quintal,
        quality1Price: 7000,
        quality2Price: 6500,
        quality3Price: 6000,
        district: 'Thoothukkudi',
        taluk: 'Kovilpatti',
        panchayat: 'Idaiseval',
        updatedAt: DateTime.now().subtract(const Duration(hours: 25)),
      );
      expect(stale.isStale, isTrue);
    });
  });

  group('Phase 6, 7 & 9: Owner Jobs, Worker Group Vacancy & Availability', () {
    test('Validates group vacancy limit, updates job status to full, creates notifications, and posts availability', () async {
      final jobRepo = JobRepository(backend);
      final availRepo = WorkerAvailabilityRepository(backend);

      final job = await jobRepo.createJobPost(
        ownerId: 'owner-1',
        workType: 'Chilli Harvest',
        workersNeeded: 4,
        daysCount: 2,
        startDate: DateTime.now().add(const Duration(days: 1)),
        dailyWage: 550,
        workingHours: '8:00 AM - 2:00 PM',
        foodAvailable: true,
        transportAvailable: false,
        district: 'Thoothukkudi',
        taluk: 'Kovilpatti',
        panchayatLocation: 'Villiseri',
        description: 'Morning harvest',
      );

      // Exceeding vacancies must throw ValidationFailure
      await expectLater(
        jobRepo.submitApplication(
          job: job,
          workerId: 'worker-group-1',
          applicationType: ApplicationType.group,
          groupLeaderName: 'Kumar',
          groupSize: 6,
          shareContactConsent: true,
          contactPhone: '+919876543210',
        ),
        throwsA(isA<ValidationFailure>()),
      );

      // Valid group application of 4 workers
      final app = await jobRepo.submitApplication(
        job: job,
        workerId: 'worker-group-1',
        applicationType: ApplicationType.group,
        groupLeaderName: 'Kumar',
        groupSize: 4,
        memberDetails: '4 harvest workers',
        shareContactConsent: false,
      );

      // Phone must remain null when consent is false
      expect(app.contactPhone, isNull);

      // Owner accepts -> job becomes full
      final newStatus = await jobRepo.respondToApplication(
        application: app,
        job: job,
        decision: ApplicationStatus.accepted,
      );
      expect(newStatus, equals(JobStatus.full));
      expect(backend.tables['notifications']!.length, greaterThanOrEqualTo(2));

      // Worker posts "I'm Free" availability -> visible on Free Workers Board
      await availRepo.postAvailability(
        workerId: 'worker-2',
        workerName: 'Muthu',
        availableFrom: DateTime.now(),
        availableTo: DateTime.now().add(const Duration(days: 3)),
        workType: 'Weeding',
        isGroup: false,
        groupSize: 1,
        district: 'Thoothukkudi',
        taluk: 'Kovilpatti',
        panchayat: 'Idaiseval',
      );
      final freeWorkers = await availRepo.fetchAvailableWorkers(taluk: 'Kovilpatti');
      expect(freeWorkers.length, equals(1));
      expect(freeWorkers.first.workerName, equals('Muthu'));
    });
  });

  group('Phase 4 & 8 Widget Tests: Multi-Role Switching & Shared Market', () {
    testWidgets('Multi-role user switches between Trader, Owner, Worker dashboards without re-login', (tester) async {
      const multiUser = AppUser(
        id: 'multi-1',
        fullName: 'Selvam',
        age: 38,
        phoneNumber: '+919876543210',
        email: 'selvam@gmail.com',
        country: 'India',
        state: 'Tamil Nadu',
        district: 'Thoothukkudi',
        taluk: 'Kovilpatti',
        panchayat: 'Idaiseval',
        roles: [UserRole.trader, UserRole.owner, UserRole.worker],
        activeRole: UserRole.trader,
      );

      final repo = AuthRepository(backend);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            backendServiceProvider.overrideWithValue(backend),
            authControllerProvider.overrideWith(
              (ref) => _StubAuthController(multiUser, repo),
            ),
          ],
          child: const Uzhavan360App(homeOverride: MainDashboardShell()),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpAndSettle();

      // Trader dashboard active
      expect(find.text('பயிர் விலை பதிவு'), findsOneWidget);

      // Switch to Owner without re-login
      await tester.tap(find.text('நில உரிமையாளர்'));
      await tester.pumpAndSettle();
      expect(find.text('வேலை பதிவு செய்'), findsOneWidget);

      // Switch to Worker without re-login
      await tester.tap(find.text('தொழிலாளி'));
      await tester.pumpAndSettle();
      expect(find.text('நான் இலவசமாக உள்ளேன்'), findsOneWidget);
    });

    testWidgets('SharedMarketPricesScreen renders empty state when zero traders submitted prices', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            backendServiceProvider.overrideWithValue(backend),
          ],
          child: const Uzhavan360App(homeOverride: SharedMarketPricesScreen()),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpAndSettle();

      expect(find.text('இன்னும் யாரும் விலை பதிவு செய்யவில்லை.'), findsOneWidget);
    });

    testWidgets('JobApplicantsScreen separates Group and Individual applicants & hides unconsented phone', (tester) async {
      backend.tables['job_applications']!.addAll([
        {
          'id': 'app-g1',
          'job_id': 'job-1',
          'worker_id': 'w-1',
          'application_type': 'group',
          'group_leader_name': 'Suresh',
          'group_size': 5,
          'member_details': '5 experienced workers',
          'share_contact_consent': false,
          'contact_phone': null,
          'status': 'pending',
        },
      ]);

      final job = JobPost(
        id: 'job-1',
        ownerId: 'owner-1',
        workType: 'Cotton Picking',
        workersNeeded: 6,
        daysCount: 2,
        startDate: DateTime.now(),
        dailyWage: 500,
        workingHours: '8:00 AM - 2:00 PM',
        foodAvailable: false,
        transportAvailable: false,
        district: 'Thoothukkudi',
        taluk: 'Kovilpatti',
        panchayatLocation: 'Idaiseval',
        description: '',
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            backendServiceProvider.overrideWithValue(backend),
          ],
          child: Uzhavan360App(homeOverride: JobApplicantsScreen(job: job)),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpAndSettle();

      expect(find.text('குழு (1)'), findsOneWidget);
      expect(find.text('தனி நபர் (0)'), findsOneWidget);
      expect(find.text('Suresh (5)'), findsOneWidget);
      expect(find.byIcon(Icons.call), findsNothing);
    });

    testWidgets('Trader setup crops show up as 1-tap icon cards in AddCropPriceScreen', (tester) async {
      final repo = CropPriceRepository(backend);
      await repo.addTradedCrop(
        traderId: 'trader-1',
        cropName: 'மஞ்சள்',
        defaultUnit: CropUnit.quintal,
        iconKey: 'spa',
      );

      const traderUser = AppUser(
        id: 'trader-1',
        fullName: 'செல்வம்',
        age: 40,
        phoneNumber: '+919876543210',
        email: 'trader@gmail.com',
        country: 'India',
        state: 'Tamil Nadu',
        district: 'Thoothukkudi',
        taluk: 'Kovilpatti',
        panchayat: 'Idaiseval',
        roles: [UserRole.trader],
        activeRole: UserRole.trader,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            backendServiceProvider.overrideWithValue(backend),
            authControllerProvider.overrideWith(
              (ref) => _StubAuthController(
                traderUser,
                AuthRepository(backend),
              ),
            ),
          ],
          child: const Uzhavan360App(homeOverride: AddCropPriceScreen()),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpAndSettle();

      // Preset crop card appears for 1-tap selection
      expect(find.text('மஞ்சள்'), findsOneWidget);
      await tester.tap(find.text('மஞ்சள்'));
      await tester.pumpAndSettle();

      // Now price fields appear cleanly
      expect(find.text('தரம் 1 விலை (₹)'), findsOneWidget);
    });

    testWidgets('TraderDashboard shows profile setup banner & ProfileAvatarWidget', (tester) async {
      const traderUser = AppUser(
        id: 'trader-1',
        fullName: 'செல்வம்',
        age: 40,
        phoneNumber: '+919876543210',
        country: 'India',
        state: 'Tamil Nadu',
        district: 'Thoothukkudi',
        taluk: 'Kovilpatti',
        panchayat: 'Idaiseval',
        roles: [UserRole.trader],
        activeRole: UserRole.trader,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            backendServiceProvider.overrideWithValue(backend),
            authControllerProvider.overrideWith(
              (ref) => _StubAuthController(
                traderUser,
                AuthRepository(backend),
              ),
            ),
          ],
          child: const Uzhavan360App(homeOverride: TraderDashboard()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('வியாபாரி சுயவிவரம் & பயிர்கள்'), findsOneWidget);
      expect(find.byType(ProfileAvatarWidget), findsOneWidget);
    });
  });
}

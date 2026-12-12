import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uzhavan360/app.dart';
import 'package:uzhavan360/core/di/app_providers.dart';
import 'package:uzhavan360/data/repositories/auth_repository.dart';
import 'package:uzhavan360/domain/models/user_role.dart';
import 'package:uzhavan360/features/auth/application/auth_controller.dart';
import 'package:uzhavan360/features/auth/presentation/login_screen.dart';
import 'package:uzhavan360/features/onboarding/presentation/main_dashboard_shell.dart';
import 'package:uzhavan360/features/onboarding/presentation/profile_setup_screen.dart';
import 'package:uzhavan360/features/onboarding/presentation/splash_screen.dart';
import 'package:uzhavan360/services/backend/supabase_backend_service.dart';
import 'package:uzhavan360/services/connectivity/connectivity_service.dart';
import 'package:uzhavan360/services/database/local_storage_service.dart';

class _FakeAuthGateway implements AuthGateway {
  bool serverReachable = true;
  bool googleEnabled = true;
  bool googleOAuthCalled = false;
  Map<String, dynamic>? savedUserRow;
  List<UserRole> savedRoles = const [];
  String? fakeUserId = 'user-123';
  String? fakeUserEmail = 'farmer@gmail.com';
  String? fakeAvatarUrl;

  @override
  bool get isReady => true;

  @override
  String? get currentUserId => fakeUserId;

  @override
  String? get currentUserEmail => fakeUserEmail;

  @override
  Future<bool> checkServerReachable() async => serverReachable;

  @override
  Future<bool> isGoogleProviderEnabled() async => googleEnabled;

  @override
  Future<void> signInWithGoogleOAuth() async {
    googleOAuthCalled = true;
  }

  @override
  Future<Map<String, dynamic>?> fetchUserRow(String userId) async => savedUserRow;

  @override
  Future<List<UserRole>> fetchUserRoles(String userId) async => savedRoles;

  @override
  Future<void> saveUserRoles(String userId, List<UserRole> roles) async {
    savedRoles = List<UserRole>.from(roles);
  }

  @override
  Future<String?> uploadAvatarBytes(String userId, Uint8List bytes) async {
    fakeAvatarUrl = 'https://example.com/avatars/$userId.jpg';
    return fakeAvatarUrl;
  }

  @override
  Future<Map<String, dynamic>> upsertUserRow(Map<String, dynamic> data) async {
    savedUserRow = Map<String, dynamic>.from(data);
    return savedUserRow!;
  }

  @override
  Future<void> signOut() async {
    fakeUserId = null;
    fakeUserEmail = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeAuthGateway fakeGateway;
  late AuthRepository authRepo;

  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await LocalStorageService.instance.init(initializeHive: false);
    ConnectivityService.mockInternetAvailable = true;

    fakeGateway = _FakeAuthGateway();
    authRepo = AuthRepository(
      SupabaseBackendService.instance,
      gateway: fakeGateway,
    );
  });

  tearDown(() {
    ConnectivityService.mockInternetAvailable = null;
  });

  group('Phase 2: Simple Google Sign-In & Phone Collection Unit Tests', () {
    test('Reports clear supabase_unreachable error when Supabase host does not resolve', () async {
      fakeGateway.serverReachable = false;
      final res = await authRepo.signInWithGoogle();
      expect(res.success, isFalse);
      expect(res.messageKey, equals('supabase_unreachable'));
      expect(fakeGateway.googleOAuthCalled, isFalse);
    });

    test('Reports clear google_provider_disabled when Google is disabled in Supabase', () async {
      fakeGateway.googleEnabled = false;
      final res = await authRepo.signInWithGoogle();
      expect(res.success, isFalse);
      expect(res.messageKey, equals('google_provider_disabled'));
      expect(fakeGateway.googleOAuthCalled, isFalse);
    });

    test('Google OAuth triggers cleanly when enabled and reachable', () async {
      final res = await authRepo.signInWithGoogle();
      expect(res.success, isTrue);
      expect(fakeGateway.googleOAuthCalled, isTrue);
    });

    test('Profile setup collects Name, Age, and 10-digit Phone without Phone OTP', () async {
      final invalidPhone = await authRepo.saveProfile(
        fullName: 'முருகன்',
        age: 42,
        phoneNumber: '12345',
      );
      expect(invalidPhone.success, isFalse);
      expect(invalidPhone.messageKey, equals('phone_invalid'));

      final invalidAge = await authRepo.saveProfile(
        fullName: 'முருகன்',
        age: 5,
        phoneNumber: '9876543210',
      );
      expect(invalidAge.success, isFalse);
      expect(invalidAge.messageKey, equals('age_invalid'));

      final valid = await authRepo.saveProfile(
        fullName: 'முருகன்',
        age: 42,
        phoneNumber: '9876543210',
      );
      expect(valid.success, isTrue);
      expect(valid.user?.fullName, equals('முருகன்'));
      expect(valid.user?.age, equals(42));
      expect(valid.user?.phoneNumber, equals('+919876543210'));
      expect(valid.user?.email, equals('farmer@gmail.com'));
      expect(LocalStorageService.instance.isProfileComplete(), isTrue);
    });
  });

  group('Phase 2: Simple LoginScreen & ProfileSetupScreen Widget Tests', () {
    testWidgets('LoginScreen shows only Google Sign-In without verification code UI', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(authRepo),
            authControllerProvider.overrideWith(
              (ref) => AuthController(authRepo, listenToAuthChanges: false),
            ),
          ],
          child: const Uzhavan360App(homeOverride: LoginScreen()),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpAndSettle();

      expect(find.text('Google உடன் தொடரவும்'), findsOneWidget);
      expect(find.text('Gmail குறியீடு பெறுக'), findsNothing);
      expect(find.textContaining('OTP சரிபார்ப்பு தேவையில்லை'), findsOneWidget);
    });

    testWidgets('ProfileSetupScreen collects Name, Age, and Phone Number without OTP', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(authRepo),
            authControllerProvider.overrideWith(
              (ref) => AuthController(authRepo, listenToAuthChanges: false),
            ),
          ],
          child: const Uzhavan360App(homeOverride: ProfileSetupScreen()),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pumpAndSettle();

      expect(find.text('முழுப் பெயர்'), findsOneWidget);
      expect(find.text('வயது'), findsOneWidget);
      expect(find.text('தொலைபேசி எண் (OTP இல்லை)'), findsOneWidget);
      expect(find.text('farmer@gmail.com'), findsOneWidget);
      expect(find.text('சுயவிவரப் படம் வைக்க தட்டவும்'), findsOneWidget);
    });

    testWidgets('SplashScreen auto-routes straight to MainDashboardShell for returning user', (tester) async {
      fakeGateway.savedUserRow = {
        'id': 'user-123',
        'email': 'farmer@gmail.com',
        'full_name': 'முருகன்',
        'age': 42,
        'phone_number': '+919876543210',
        'district': 'Thoothukkudi',
        'taluk': 'Kovilpatti',
        'panchayat': 'Idaiseval',
        'preferred_language': 'ta',
      };
      fakeGateway.savedRoles = const [UserRole.trader];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(authRepo),
            authControllerProvider.overrideWith(
              (ref) => AuthController(authRepo, listenToAuthChanges: false),
            ),
          ],
          child: const Uzhavan360App(homeOverride: SplashScreen()),
        ),
      );

      // SplashScreen waits 1500ms before navigating.
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await tester.pumpAndSettle();

      expect(find.byType(MainDashboardShell), findsOneWidget);
    });
  });
}

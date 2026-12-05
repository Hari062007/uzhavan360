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
import 'package:uzhavan360/features/onboarding/presentation/profile_setup_screen.dart';
import 'package:uzhavan360/services/backend/supabase_backend_service.dart';
import 'package:uzhavan360/services/connectivity/connectivity_service.dart';
import 'package:uzhavan360/services/database/local_storage_service.dart';

class _FakeAuthGateway implements AuthGateway {
  bool serverReachable = true;
  bool googleOAuthCalled = false;
  String? sentEmail;
  Map<String, dynamic>? savedUserRow;
  String? fakeUserId = 'user-123';
  String? fakeUserEmail = 'farmer@gmail.com';

  @override
  bool get isReady => true;

  @override
  String? get currentUserId => fakeUserId;

  @override
  String? get currentUserEmail => fakeUserEmail;

  @override
  Future<bool> checkServerReachable() async => serverReachable;

  @override
  Future<void> signInWithGoogleOAuth() async {
    googleOAuthCalled = true;
  }

  @override
  Future<void> sendEmailVerificationCode(String email) async {
    sentEmail = email;
  }

  @override
  Future<bool> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    return code == '654321';
  }

  @override
  Future<Map<String, dynamic>?> fetchUserRow(String userId) async => savedUserRow;

  @override
  Future<List<UserRole>> fetchUserRoles(String userId) async => const [];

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

  group('Phase 2: Gmail Auth & Phone Collection Unit Tests', () {
    test('Rejects invalid Gmail format before contacting Supabase', () async {
      final res = await authRepo.sendGmailVerificationCode('not-an-email');
      expect(res.success, isFalse);
      expect(res.messageKey, equals('email_invalid'));
      expect(fakeGateway.sentEmail, isNull);
    });

    test('Reports clear supabase_unreachable error when Supabase host does not resolve', () async {
      fakeGateway.serverReachable = false;
      final res = await authRepo.sendGmailVerificationCode('farmer@gmail.com');
      expect(res.success, isFalse);
      expect(res.messageKey, equals('supabase_unreachable'));
    });

    test('Sends and verifies 6-digit Gmail verification code cleanly', () async {
      final sendRes = await authRepo.sendGmailVerificationCode('Farmer@gmail.com');
      expect(sendRes.success, isTrue);
      expect(fakeGateway.sentEmail, equals('farmer@gmail.com'));

      final badVerify = await authRepo.verifyGmailCode(
        email: 'farmer@gmail.com',
        code: '000000',
      );
      expect(badVerify.success, isFalse);
      expect(badVerify.messageKey, equals('email_code_invalid'));

      final goodVerify = await authRepo.verifyGmailCode(
        email: 'farmer@gmail.com',
        code: '654321',
      );
      expect(goodVerify.success, isTrue);
    });

    test('Google OAuth triggers cleanly when Supabase host is reachable', () async {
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

  group('Phase 2: LoginScreen & ProfileSetupScreen Widget Tests', () {
    testWidgets('LoginScreen displays Gmail login and NO Phone OTP UI', (tester) async {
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

      expect(find.text('Google (Gmail) உடன் தொடரவும்'), findsOneWidget);
      expect(find.text('Gmail குறியீடு பெறுக'), findsOneWidget);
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
    });
  });
}

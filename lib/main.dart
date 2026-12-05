import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'services/backend/supabase_backend_service.dart';
import 'services/database/local_storage_service.dart';
import 'services/notifications/notification_service.dart';
import 'services/voice/voice_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize local storage (Hive + SharedPreferences, zero sample data)
  await LocalStorageService.instance.init();

  // 2. Initialize Voice Assistant (TTS + STT)
  await VoiceService.instance.init();

  // 3. Initialize Backend Service (Supabase)
  await SupabaseBackendService.instance.initialize();

  // 4. Safely initialize Push Notifications (FCM)
  await NotificationService.instance.init();

  runApp(
    const ProviderScope(
      child: Uzhavan360App(),
    ),
  );
}

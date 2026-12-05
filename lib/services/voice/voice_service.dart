import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../core/localization/supported_languages.dart';
import '../database/local_storage_service.dart';

/// Unified Voice Assistant Service (TTS + STT) supporting Tamil & selected languages.
class VoiceService {
  VoiceService._();

  static final VoiceService instance = VoiceService._();

  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();

  bool _ttsInitialized = false;
  bool _sttInitialized = false;

  bool get isEnabled => LocalStorageService.instance.isVoiceAssistantEnabled();

  Future<void> setEnabled(bool enabled) async {
    await LocalStorageService.instance.setVoiceAssistantEnabled(enabled);
    if (!enabled) {
      await stopSpeaking();
      await stopListening();
    }
  }

  Future<void> init() async {
    if (!_ttsInitialized) {
      try {
        await _tts.setSpeechRate(0.45);
        await _tts.setVolume(1.0);
        await _tts.setPitch(1.0);
        await setLanguage(LocalStorageService.instance.getLanguageCode());
        _ttsInitialized = true;
      } catch (e) {
        debugPrint('TTS initialization skipped: $e');
      }
    }
  }

  Future<void> setLanguage(String languageCode) async {
    final lang = SupportedLanguages.fromCode(languageCode);
    try {
      await _tts.setLanguage(lang.ttsLocale);
    } catch (_) {}
  }

  Future<void> speak(String text) async {
    if (!isEnabled || text.trim().isEmpty) return;
    if (!_ttsInitialized) await init();
    try {
      await setLanguage(LocalStorageService.instance.getLanguageCode());
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS speak error: $e');
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<bool> startListening({
    required void Function(String recognizedWords) onResult,
  }) async {
    if (!isEnabled) return false;
    try {
      if (!_sttInitialized) {
        _sttInitialized = await _stt.initialize(
          onError: (err) => debugPrint('STT error: ${err.errorMsg}'),
        );
      }
      if (!_sttInitialized) return false;

      final lang = SupportedLanguages.fromCode(
        LocalStorageService.instance.getLanguageCode(),
      );
      await _stt.listen(
        listenOptions: SpeechListenOptions(
          localeId: lang.ttsLocale.replaceAll('-', '_'),
        ),
        onResult: (result) => onResult(result.recognizedWords),
      );
      return true;
    } catch (e) {
      debugPrint('STT startListening error: $e');
      return false;
    }
  }

  Future<void> stopListening() async {
    try {
      if (_stt.isListening) {
        await _stt.stop();
      }
    } catch (_) {}
  }
}

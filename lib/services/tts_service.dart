import 'package:flutter_tts/flutter_tts.dart';

/// 发音服务：Android 系统 TTS。
/// 界面必须明确标注“系统合成发音”——本 App 没有任何真人录音，
/// 不得把系统合成说成真人发音。TTS 不可用时返回 false，由界面给提示。
class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  Future<bool> init() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.85);
      _ready = true;
      return true;
    } catch (_) {
      _ready = false;
      return false;
    }
  }

  Future<bool> speak(String text) async {
    if (!_ready) {
      if (!await init()) return false;
    }
    try {
      await _tts.stop();
      await _tts.speak(text);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}

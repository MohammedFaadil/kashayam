import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../core/i18n.dart';
import '../core/theme.dart';

/// Reads names aloud using the phone's own text-to-speech voices.
class Speech {
  Speech._();
  static final instance = Speech._();
  final _tts = FlutterTts();

  Future<bool> say(String text, String lang) async {
    try {
      await _tts.stop();
      final locale = kTtsLocale[lang] ?? 'en-IN';
      final available = await _tts.isLanguageAvailable(locale);
      await _tts.setLanguage(available == true ? locale : 'en-US');
      await _tts.setSpeechRate(0.4);
      await _tts.speak(text);
      return available == true;
    } catch (e) {
      debugPrint('Speech failed: $e');
      return false;
    }
  }
}

/// Speaker button that pronounces a herb or Kashayam name.
class SpeakButton extends StatelessWidget {
  const SpeakButton(this.text, this.lang, {super.key, this.size = 36, this.color = C.mint});
  final String text, lang;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => IconBox(
        Icons.volume_up_rounded,
        size: size,
        color: color,
        iconColor: C.green,
        tooltip: 'Pronounce $text',
        onTap: () async {
          final ok = await Speech.instance.say(text, lang);
          if (!ok && context.mounted) {
            toast(context, 'No ${kLanguageEnglishNames[lang]} voice found. Add it in your phone’s text-to-speech settings.');
          }
        },
      );
}

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:killzone_owner/core/theme/app_icon_font.dart';

/// Loads the bundled Vazirmatn font so widget tests lay out Persian text with
/// real glyph metrics instead of the square test font.
Future<void> loadAppFonts() async {
  final loader = FontLoader('Vazirmatn');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = File('assets/fonts/Vazirmatn-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
  await loadAppIconFont();
}

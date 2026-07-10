import 'package:flutter/material.dart';

import 'models/models.dart';

/// Emberkeep palette — firelit warm dark. Banked embers in a dark keep:
/// espresso near-black, cream text, terracotta ember accent, amber glow,
/// sage for the kind voice. Warm earth throughout, nothing cold. Screens
/// sit in hearthlight: darker up top, faintly fire-warmed toward the base
/// (see [HearthBackground]), so the whole app reads as lit from below.
abstract final class EPalette {
  static const bg = Color(0xFF1E1410); // the keep at night, warmer espresso
  static const bgDeep = Color(0xFF160D09); // top of the hearth gradient
  static const hearth = Color(0xFF2B1811); // fire-warmed base of the gradient
  static const surface = Color(0xFF2C2018); // cards / sheets
  static const surfaceHigh = Color(0xFF382A1F); // raised chips, inputs
  static const ember = Color(0xFFE08850); // primary accent, terracotta ember
  static const emberDeep = Color(0xFFB96B3F);
  static const glow = Color(0xFFF2B368); // amber glow — streaks, wins
  static const flameCore = Color(0xFFFBE4BE); // the flame's candle-bright heart
  static const sage = Color(0xFF9DB18F); // kind voice
  static const clay = Color(0xFFC98F7E); // lessons, warm clay
  static const cream = Color(0xFFF4EADD); // primary text
  static const creamSoft = Color(0xFFBFAA95); // secondary text
  static const line = Color(0xFF453222); // hairline borders
}

/// Each pillar gets its own warm tint — the feed reads as one fire,
/// many kinds of ember.
Color kindColor(EntryKind k) => switch (k) {
      EntryKind.win => EPalette.glow,
      EntryKind.receipt => EPalette.ember,
      EntryKind.reframe => EPalette.sage,
      EntryKind.lesson => EPalette.clay,
    };

String kindLabel(EntryKind k) => switch (k) {
      EntryKind.win => 'Small win',
      EntryKind.receipt => 'Receipt',
      EntryKind.reframe => 'Kind voice',
      EntryKind.lesson => 'Lesson',
    };

ThemeData emberkeepTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: EPalette.ember,
    onPrimary: EPalette.bg,
    primaryContainer: Color(0xFF4A2F1F),
    onPrimaryContainer: EPalette.glow,
    secondary: EPalette.sage,
    onSecondary: EPalette.bg,
    secondaryContainer: Color(0xFF33402C),
    onSecondaryContainer: EPalette.sage,
    tertiary: EPalette.glow,
    onTertiary: EPalette.bg,
    error: Color(0xFFD08373),
    onError: EPalette.bg,
    surface: EPalette.bg,
    onSurface: EPalette.cream,
    surfaceContainerHighest: EPalette.surface,
    onSurfaceVariant: EPalette.creamSoft,
    outline: EPalette.line,
    outlineVariant: EPalette.line,
    shadow: Color(0x66000000),
    scrim: Color(0x99000000),
    inverseSurface: EPalette.cream,
    onInverseSurface: EPalette.bg,
    inversePrimary: EPalette.emberDeep,
  );

  final base = ThemeData(useMaterial3: true, colorScheme: scheme);

  return base.copyWith(
    scaffoldBackgroundColor: EPalette.bg,
    appBarTheme: const AppBarTheme(
      // Transparent so the hearth gradient reads through — every screen
      // sits in the same firelight instead of under a flat bar.
      backgroundColor: Colors.transparent,
      foregroundColor: EPalette.cream,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Lora',
        fontSize: 26,
        fontWeight: FontWeight.w600,
        color: EPalette.cream,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: EPalette.surface,
      indicatorColor: scheme.primaryContainer,
      iconTheme: const WidgetStatePropertyAll(
        IconThemeData(color: EPalette.cream),
      ),
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 12, color: EPalette.cream),
      ),
    ),
    cardTheme: CardThemeData(
      color: EPalette.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: EPalette.line),
      ),
      margin: EdgeInsets.zero,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: EPalette.ember,
        foregroundColor: EPalette.bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: EPalette.ember,
      foregroundColor: EPalette.bg,
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: EPalette.surfaceHigh,
      side: const BorderSide(color: EPalette.line),
      labelStyle: const TextStyle(color: EPalette.cream),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: EPalette.surfaceHigh,
      hintStyle: const TextStyle(color: EPalette.creamSoft),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: EPalette.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: EPalette.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: EPalette.ember, width: 1.5),
      ),
    ),
    dividerTheme: const DividerThemeData(color: EPalette.line, thickness: 1),
  );
}

/// Serif style for entry text — her own words are the heart of the app.
const entryTextStyle = TextStyle(
  fontFamily: 'Lora',
  fontSize: 17,
  height: 1.45,
  color: EPalette.cream,
);

/// The critic's line — present but quiet; the answer outshines it.
const criticTextStyle = TextStyle(
  fontFamily: 'Lora',
  fontStyle: FontStyle.italic,
  fontSize: 14.5,
  height: 1.4,
  color: EPalette.creamSoft,
);

const metaTextStyle = TextStyle(
  fontSize: 12.5,
  color: EPalette.creamSoft,
);

/// The room the keep lives in: a slow fade from near-black up top to a
/// fire-warmed base, with one soft ember glow pooled low behind the
/// content — the light of a hearth just below the frame. Static and cheap;
/// the warmth that MOVES lives in EmberFire. Tab screens keep transparent
/// scaffolds so this shows through everywhere.
class HearthBackground extends StatelessWidget {
  const HearthBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [EPalette.bgDeep, EPalette.bg, EPalette.hearth],
          stops: [0.0, 0.45, 1.0],
        ),
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, 1.3),
            radius: 1.15,
            colors: [Color(0x30E08850), Color(0x00E08850)],
          ),
        ),
        child: child,
      ),
    );
  }
}

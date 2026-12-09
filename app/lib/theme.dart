import 'package:flutter/material.dart';

import 'models/models.dart';

/// Emberkeep palette — "Ember & Rose, kept." A mix of three directions
/// (Allysa, 2026-12-09): the dusk base and pink hero of **Ember & Rose**,
/// warmed with **Keepsake's** terracotta + rose + cream. A plum-dusk keep
/// lit from below: rose-pink is the hero (Log button, nav, prompt, focus),
/// the fire itself stays ember-and-gold (a flame isn't pink), and the four
/// pillars keep their own warm tints. Evening-lit, intimate, never clinical.
abstract final class EPalette {
  static const bg = Color(0xFF241627); // the keep at dusk — warm plum
  static const bgDeep = Color(0xFF1A0F1D); // top of the hearth gradient
  static const hearth = Color(0xFF3A2232); // fire-warmed plum base of gradient
  static const surface = Color(0xFF33203A); // cards / sheets
  static const surfaceHigh = Color(0xFF41294A); // raised chips, inputs
  static const rose = Color(0xFFF0A7B6); // the hero — rose-pink, primary accent
  static const roseDeep = Color(0xFFD98298); // pressed / inverse rose
  static const ember = Color(0xFFDB8A58); // terracotta ember — the fire + Receipt
  static const emberDeep = Color(0xFFB5663C);
  static const glow = Color(0xFFF6C88A); // gold glow — streaks, wins, the flame
  static const flameCore = Color(0xFFFBE9CC); // the flame's candle-bright heart
  static const sage = Color(0xFF9DB18F); // kind voice
  static const clay = Color(0xFFD9998B); // lessons, clay-rose
  static const cream = Color(0xFFF5E8E6); // primary text — warm rose-cream
  static const creamSoft = Color(0xFFC6AEB4); // secondary text — soft mauve
  static const line = Color(0xFF4A3348); // hairline borders — plum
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
    primary: EPalette.rose,
    onPrimary: EPalette.bgDeep,
    primaryContainer: Color(0xFF512E46),
    onPrimaryContainer: EPalette.rose,
    secondary: EPalette.sage,
    onSecondary: EPalette.bgDeep,
    secondaryContainer: Color(0xFF34402D),
    onSecondaryContainer: EPalette.sage,
    tertiary: EPalette.glow,
    onTertiary: EPalette.bgDeep,
    error: Color(0xFFE39488),
    onError: EPalette.bgDeep,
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
    inversePrimary: EPalette.roseDeep,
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
        backgroundColor: EPalette.rose,
        foregroundColor: EPalette.bgDeep,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: EPalette.rose,
      foregroundColor: EPalette.bgDeep,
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
        borderSide: const BorderSide(color: EPalette.rose, width: 1.5),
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
            // Fire-warmed ember pooled low, with a faint rose flush at the
            // base so the dusk keep reads lit by both hearth and hero.
            colors: [Color(0x33E0935E), Color(0x00E0935E)],
          ),
        ),
        child: child,
      ),
    );
  }
}

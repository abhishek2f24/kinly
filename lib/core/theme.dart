import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Warm, editorial "family journal" palette — terracotta accent on a cream
// base, with two deep "hero" tones (olive + espresso) reserved for
// emphasis cards (e.g. Bills/Chat teasers), matching the reference design.
// Names are kept as `kinlyGreen*` etc. even though the color itself is no
// longer green, since these tokens are referenced by their semantic role
// (primary accent / ink / muted / line / surface tint) in ~50+ call sites
// across the app — renaming the constants would be a much larger, riskier
// change than repointing their values.
const kinlyGreen = Color(0xFFC2694B); // primary accent (was bright green)
const kinlyGreenDeep = Color(0xFFA34F37); // pressed/deep accent
const kinlyInk = Color(0xFF2A2118); // warm near-black text
const kinlyMuted = Color(0xFF8A8378); // warm muted gray
const kinlyLine = Color(0xFFEFE4D6); // warm hairline border
const kinlyMist = Color(0xFFF3E9DC); // warm surface tint (chips, mist bg)
const kinlySoft = Color(0xFFF1E6D8); // warm input fill

/// Warm cream app background — the "paper" tone from the reference design.
const kinlyCream = Color(0xFFF7EEE1);

/// Deep olive — reserved for one "hero" emphasis card style (e.g. a
/// finances/bills teaser), matching the reference's solid dark-green card.
const kinlyOlive = Color(0xFF4F5D42);

/// Near-black warm brown — the other "hero" emphasis card style (e.g. a
/// chat/feed teaser), matching the reference's solid near-black card.
const kinlyEspresso = Color(0xFF241C15);

/// Soft blush highlight, e.g. for a "today" calendar event bar.
const kinlyBlush = Color(0xFFF3DAD3);

/// Soft sage highlight, e.g. for a secondary calendar event bar.
const kinlySage = Color(0xFFE8E6DD);

ThemeData get appTheme {
  // Font files aren't bundled as local assets, so runtime fetching must stay
  // enabled — disabling it with no bundled fallback throws an unhandled
  // exception on every themed Text widget, which is what was causing whole
  // screens to render blank.
  GoogleFonts.config.allowRuntimeFetching = true;

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: kinlyGreen,
      brightness: Brightness.light,
      primary: kinlyGreen,
      surface: kinlyCream,
    ),
  );

  // Editorial serif reserved for display/headline text (page titles, the
  // day/date headline) — everything smaller stays a clean sans for
  // readability, matching the reference's "serif headline, sans body" mix.
  final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
      .copyWith(
        displayMedium: GoogleFonts.playfairDisplay(
          fontSize: 38,
          fontWeight: FontWeight.w700,
          fontStyle: FontStyle.italic,
          color: kinlyGreenDeep,
          letterSpacing: 0,
        ),
        headlineLarge: GoogleFonts.playfairDisplay(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: kinlyInk,
          letterSpacing: 0,
        ),
        headlineMedium: GoogleFonts.playfairDisplay(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: kinlyInk,
          letterSpacing: 0,
        ),
        headlineSmall: GoogleFonts.playfairDisplay(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: kinlyInk,
          letterSpacing: 0,
        ),
        titleLarge: GoogleFonts.plusJakartaSans(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: kinlyInk,
          letterSpacing: 0,
        ),
        titleMedium: GoogleFonts.plusJakartaSans(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: kinlyInk,
          letterSpacing: 0,
        ),
        bodyLarge: GoogleFonts.plusJakartaSans(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: kinlyInk,
          letterSpacing: 0,
        ),
        bodyMedium: GoogleFonts.plusJakartaSans(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: kinlyInk,
          letterSpacing: 0,
        ),
        bodySmall: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: kinlyMuted,
          letterSpacing: 0,
        ),
        labelLarge: GoogleFonts.plusJakartaSans(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: kinlyInk,
          letterSpacing: 0,
        ),
        // Small-caps-style section labels ("CHORES", "UPCOMING BILLS") —
        // callers should combine this with `.toUpperCase()` on the string.
        labelSmall: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: kinlyMuted,
          letterSpacing: 1.1,
        ),
      );

  return base.copyWith(
    scaffoldBackgroundColor: kinlyCream,
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: kinlyCream,
      foregroundColor: kinlyInk,
      titleTextStyle: textTheme.headlineSmall,
    ),
    cardTheme: CardThemeData(
      color: const Color(0xFFFDFAF5),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: kinlyLine),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kinlySoft,
      hintStyle: textTheme.bodyLarge?.copyWith(color: kinlyMuted),
      labelStyle: textTheme.bodyMedium?.copyWith(color: kinlyMuted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: kinlyGreen, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: Color(0xFFC95F5F), width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(22),
        borderSide: const BorderSide(color: Color(0xFFC95F5F), width: 1.4),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: kinlyGreenDeep,
        textStyle: textTheme.labelLarge,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kinlyGreen,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(58),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        elevation: 0,
        textStyle: textTheme.titleMedium?.copyWith(color: Colors.white),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kinlyGreenDeep,
        side: const BorderSide(color: kinlyGreen, width: 1.3),
        minimumSize: const Size.fromHeight(58),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        textStyle: textTheme.titleMedium,
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      backgroundColor: kinlyMist,
      selectedColor: kinlyGreen.withValues(alpha: 0.14),
      side: BorderSide.none,
      labelStyle: textTheme.bodyMedium!,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    ),
    dividerTheme: const DividerThemeData(color: kinlyLine, thickness: 1),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
    ),
    splashFactory: NoSplash.splashFactory,
  );
}

class FrostedPanel extends StatelessWidget {
  const FrostedPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 28,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFFDFAF5).withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: const Color(0xFFFDFAF5).withValues(alpha: 0.7),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

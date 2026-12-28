// e-PANTAU MDJ design system — "Civic" light theme.
//
// Direction (ui-ux-pro-max: "Accessible & Ethical", government/public sector):
// navy + civic blue for structure and actions, Majlis Daerah Jelebu crest
// red/yellow used only as a thin brand stripe, traffic-light colours reserved
// for task status. Body text >= 14px, all text pairs >= 4.5:1 contrast.
//
// Class names keep the historical `Clay*` prefix so existing pages pick up the
// new tokens without a mass rename.

import 'package:flutter/material.dart';

/// Colour tokens. Use these — never raw hex — inside pages and widgets.
class ClayColors {
  // Surfaces
  static const Color pageBackground = Color(0xFFF1F5F9); // slate-100
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF8FAFC); // slate-50, inset areas
  static const Color heroBanner = Color(0xFF0B2545); // header navy
  static const Color heroBannerEnd = Color(0xFF13315C);
  static const Color navSurface = Color(0xF20B2545); // floating nav capsule (navy, 95%)
  static const Color iconBackground = Color(0xFFE0F2FE); // sky-100

  // Actions
  static const Color primaryAccent = Color(0xFF0369A1); // sky-700, 5.9:1 on white
  static const Color primaryPressed = Color(0xFF075985); // sky-800
  static const Color secondaryAccent = Color(0xFF1E3A5F); // navy, 11:1 on white

  // Brand (Majlis Daerah Jelebu crest) — decoration only, never for status.
  static const Color brandRed = Color(0xFFB3261E);
  static const Color brandYellow = Color(0xFFE3CF2B);

  // Lines
  static const Color borderColor = Color(0xFFDCE3EA);
  static const Color borderStrong = Color(0xFFB6C2CF);
  static const Color focusRing = Color(0xFF0369A1);

  // Text
  static const Color textPrimary = Color(0xFF0F172A); // slate-900
  static const Color textSecondary = Color(0xFF475569); // slate-600, 7.5:1
  static const Color textMuted = Color(0xFF64748B); // slate-500, 4.8:1 (min for text)
  static const Color textDisabled = Color(0xFF94A3B8); // non-text only
  static const Color textOnDark = Color(0xFFFFFFFF);
  static const Color textOnDarkMuted = Color(0xFFCBD5E1); // 9:1 on header navy
  static const Color statNumber = Color(0xFF0F172A);

  // Badges
  static const Color badgeBackground = Color(0xFFE0F2FE);
  static const Color badgeText = Color(0xFF075985);

  // Semantic
  static const Color clayRed = Color(0xFFDC2626);
  static const Color success = Color(0xFF15803D);

  // Legacy aliases kept for compatibility
  static const Color clayBlue = primaryAccent;
  static const Color clayGreen = success;
  static const Color clayYellow = Color(0xFFB45309);
  static const Color bgDark = Color(0xFF0F172A);
  static const Color cardSurfaceDark = Color(0xFF1E293B);
  static const Color textLight = Color(0xFFFFFFFF);
}

/// 4pt spacing scale.
class ClaySpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;
  static const double pagePadding = 16.0;
  static const double cardPadding = 16.0;
  static const double bottomNavHeight = 66.0;
}

/// Elevation: flat surfaces separated by borders, one soft shadow for raised items.
class ClayShadows {
  static List<BoxShadow> get none => [];
  static List<BoxShadow> get raised => const [
        BoxShadow(color: Color(0x140F172A), blurRadius: 12, offset: Offset(0, 4)),
      ];

  /// Card that overlaps the hero header.
  static List<BoxShadow> get overlap => const [
        BoxShadow(color: Color(0x330B2545), blurRadius: 24, spreadRadius: -6, offset: Offset(0, 10)),
      ];

  /// Floating bottom navigation capsule.
  static List<BoxShadow> get floating => const [
        BoxShadow(color: Color(0x40020817), blurRadius: 24, spreadRadius: -6, offset: Offset(0, 10)),
      ];
}

/// Gradients ("Kaca Biru" header and nav).
class ClayGradients {
  /// Hero header: navy -> deep blue -> civic blue. White text >= 5.9:1 everywhere.
  static const LinearGradient hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0B2545), Color(0xFF0F3A6B), ClayColors.primaryAccent],
    stops: [0, 0.55, 1],
  );

  /// Active pill in the floating nav. White label >= 5.9:1.
  static const LinearGradient navPill = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [ClayColors.primaryAccent, ClayColors.primaryPressed],
  );
}

/// Corner radii.
class ClayRadius {
  static const double card = 16.0;
  static const double hero = 28.0;
  static const double button = 12.0;
  static const double input = 12.0;
  static const double bottomNav = 0.0;
  static const double dialog = 20.0;
  static const double nav = 24.0;
  static const double sheet = 20.0;
  static const double chip = 999.0;
  static const double avatar = 999.0;
  static const double metricCard = 16.0;
}

/// Type scale (system font: Roboto on Android, SF on iOS). Minimum 12px, body 14px.
class ClayTypography {
  static const TextStyle pageTitle = TextStyle(
    fontSize: 22,
    height: 1.25,
    fontWeight: FontWeight.w700,
    color: ClayColors.textPrimary,
    letterSpacing: -0.2,
  );

  static const TextStyle heroGreeting = TextStyle(
    fontSize: 20,
    height: 1.25,
    fontWeight: FontWeight.w700,
    color: ClayColors.textOnDark,
  );

  static const TextStyle heroSubtitle = TextStyle(
    fontSize: 13,
    height: 1.35,
    fontWeight: FontWeight.w400,
    color: ClayColors.textOnDarkMuted,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w700,
    color: ClayColors.textPrimary,
  );

  static const TextStyle cardTitle = TextStyle(
    fontSize: 15,
    height: 1.35,
    fontWeight: FontWeight.w600,
    color: ClayColors.textPrimary,
  );

  static const TextStyle cardSubtitle = TextStyle(
    fontSize: 13,
    height: 1.4,
    fontWeight: FontWeight.w400,
    color: ClayColors.textSecondary,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: ClayColors.textSecondary,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: 13,
    height: 1.4,
    fontWeight: FontWeight.w400,
    color: ClayColors.textSecondary,
  );

  static const TextStyle metadata = TextStyle(
    fontSize: 12,
    height: 1.35,
    fontWeight: FontWeight.w500,
    color: ClayColors.textSecondary,
  );

  static const TextStyle button = TextStyle(
    fontSize: 15,
    height: 1.2,
    fontWeight: FontWeight.w600,
    color: ClayColors.cardSurface,
    letterSpacing: 0.1,
  );

  static const TextStyle statValue = TextStyle(
    fontSize: 28,
    height: 1.1,
    fontWeight: FontWeight.w700,
    color: ClayColors.statNumber,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle statLabel = TextStyle(
    fontSize: 13,
    height: 1.3,
    fontWeight: FontWeight.w500,
    color: ClayColors.textSecondary,
  );

  static const TextStyle navLabel = TextStyle(
    fontSize: 12,
    height: 1.2,
    fontWeight: FontWeight.w500,
    color: ClayColors.textMuted,
  );
}

/// Decoration helpers.
class ClayDecorations {
  static BoxDecoration container({
    Color color = ClayColors.cardSurface,
    double radius = ClayRadius.card,
    List<BoxShadow>? shadows,
    Border? border,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: shadows ?? ClayShadows.none,
      border: border ?? Border.all(color: ClayColors.borderColor),
    );
  }

  static BoxDecoration pressed({
    Color color = ClayColors.surfaceSubtle,
    double radius = ClayRadius.card,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: ClayColors.borderStrong),
    );
  }

  static BoxDecoration surface({double radius = ClayRadius.card}) {
    return BoxDecoration(
      color: ClayColors.surfaceSubtle,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: ClayColors.borderColor),
    );
  }
}

/// MaterialApp theme.
class ClayTheme {
  static ThemeData get theme {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: ClayColors.primaryAccent,
      onPrimary: Colors.white,
      primaryContainer: ClayColors.iconBackground,
      onPrimaryContainer: ClayColors.badgeText,
      secondary: ClayColors.secondaryAccent,
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFE2E8F0),
      onSecondaryContainer: ClayColors.secondaryAccent,
      tertiary: ClayColors.brandRed,
      onTertiary: Colors.white,
      error: ClayColors.clayRed,
      onError: Colors.white,
      surface: ClayColors.cardSurface,
      onSurface: ClayColors.textPrimary,
      onSurfaceVariant: ClayColors.textSecondary,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: ClayColors.surfaceSubtle,
      surfaceContainer: ClayColors.pageBackground,
      surfaceContainerHigh: Color(0xFFE2E8F0),
      outline: ClayColors.borderStrong,
      outlineVariant: ClayColors.borderColor,
    );

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(ClayRadius.input),
      borderSide: const BorderSide(color: ClayColors.borderStrong),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: ClayColors.pageBackground,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      textTheme: const TextTheme(
        headlineLarge: ClayTypography.pageTitle,
        headlineMedium: ClayTypography.pageTitle,
        headlineSmall: ClayTypography.sectionTitle,
        titleLarge: ClayTypography.sectionTitle,
        titleMedium: ClayTypography.cardTitle,
        titleSmall: ClayTypography.cardSubtitle,
        bodyLarge: TextStyle(fontSize: 16, height: 1.5, color: ClayColors.textPrimary),
        bodyMedium: TextStyle(fontSize: 14, height: 1.45, color: ClayColors.textPrimary),
        bodySmall: ClayTypography.bodySmall,
        labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        labelMedium: ClayTypography.metadata,
        labelSmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
      ),
      iconTheme: const IconThemeData(color: ClayColors.textSecondary),
      dividerTheme: const DividerThemeData(color: ClayColors.borderColor, thickness: 1, space: 1),
      appBarTheme: const AppBarTheme(
        backgroundColor: ClayColors.heroBanner,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
        iconTheme: IconThemeData(color: Colors.white),
        actionsIconTheme: IconThemeData(color: Colors.white),
      ),
      cardTheme: CardThemeData(
        color: ClayColors.cardSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ClayRadius.card),
          side: const BorderSide(color: ClayColors.borderColor),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: ClayColors.primaryAccent,
        textColor: ClayColors.textPrimary,
        titleTextStyle: ClayTypography.cardTitle,
        subtitleTextStyle: ClayTypography.cardSubtitle,
        minVerticalPadding: 10,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: ClayColors.cardSurface,
        selectedItemColor: ClayColors.primaryAccent,
        unselectedItemColor: ClayColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ClayColors.cardSurface,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: ClayColors.focusRing, width: 2),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: ClayColors.clayRed),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: ClayColors.clayRed, width: 2),
        ),
        labelStyle: const TextStyle(fontSize: 15, color: ClayColors.textSecondary),
        floatingLabelStyle: const TextStyle(color: ClayColors.primaryAccent, fontWeight: FontWeight.w600),
        hintStyle: const TextStyle(fontSize: 14, color: ClayColors.textMuted),
        helperStyle: ClayTypography.bodySmall,
        errorStyle: const TextStyle(fontSize: 13, color: ClayColors.clayRed),
        prefixIconColor: ClayColors.textSecondary,
        suffixIconColor: ClayColors.textSecondary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ClayColors.primaryAccent,
          foregroundColor: Colors.white,
          minimumSize: const Size(88, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ClayRadius.button)),
          textStyle: ClayTypography.button,
          elevation: 0,
          disabledBackgroundColor: const Color(0xFFE2E8F0),
          disabledForegroundColor: ClayColors.textMuted,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ClayColors.primaryAccent,
          foregroundColor: Colors.white,
          minimumSize: const Size(88, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ClayRadius.button)),
          textStyle: ClayTypography.button,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ClayColors.primaryAccent,
          minimumSize: const Size(88, 48),
          side: const BorderSide(color: ClayColors.borderStrong),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ClayRadius.button)),
          textStyle: ClayTypography.button,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ClayColors.primaryAccent,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: ClayColors.primaryAccent,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: ClayColors.cardSurface,
        selectedColor: ClayColors.iconBackground,
        side: const BorderSide(color: ClayColors.borderStrong),
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: ClayColors.textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ClayRadius.chip)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: ClayColors.iconBackground,
          selectedForegroundColor: ClayColors.badgeText,
          side: const BorderSide(color: ClayColors.borderStrong),
        ),
      ),
      // Every TabBar in the app sits in a navy AppBar.bottom.
      tabBarTheme: const TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: ClayColors.textOnDarkMuted,
        indicatorColor: ClayColors.brandYellow,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: ClayColors.primaryAccent),
      dialogTheme: DialogThemeData(
        backgroundColor: ClayColors.cardSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ClayRadius.dialog)),
        titleTextStyle: ClayTypography.sectionTitle,
        contentTextStyle: const TextStyle(fontSize: 15, height: 1.5, color: ClayColors.textSecondary),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: ClayColors.cardSurface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(ClayRadius.sheet)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ClayColors.textPrimary,
        contentTextStyle: const TextStyle(fontSize: 14, color: Colors.white),
        actionTextColor: ClayColors.brandYellow,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      }),
    );
  }
}

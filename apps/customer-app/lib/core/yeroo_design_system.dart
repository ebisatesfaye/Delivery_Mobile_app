import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Official Yeroo Solutions brand colors.
/// Permanent palette across all Yeroo Delivery modules and applications:
/// - Rich Black: #101820
/// - Vivid Yellow: #FEE715
/// - White: #FFFFFF
class YerooColors {
  YerooColors._();

  static const Color richBlack = Color(0xFF101820);
  static const Color vividYellow = Color(0xFFFEE715);
  static const Color white = Color(0xFFFFFFFF);

  // Compile-time constant tints derived solely from #101820, #FEE715, and #FFFFFF.
  static const Color darkSurface = Color(0xFF1E262D);      // 6% white over #101820
  static const Color darkElevated = Color(0xFF2D343B);     // 12% white over #101820
  static const Color lightSurfaceTint = Color(0xFFF8F8F9); // 3% #101820 over #FFFFFF
  static const Color lightBorder = Color(0x14101820);      // 8% #101820
  static const Color darkBorder = Color(0x1FFFFFFF);       // 12% #FFFFFF
  static const Color mutedOnLight = Color(0x9E101820);     // 62% #101820
  static const Color subtleOnLight = Color(0x73101820);    // 45% #101820
  static const Color mutedOnDark = Color(0xB8FFFFFF);      // 72% #FFFFFF
  static const Color yellowTint = Color(0x29FEE715);       // 16% #FEE715
}

class YerooSpacing {
  YerooSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;
}

class YerooRadius {
  YerooRadius._();

  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double pill = 30.0;
}

class YerooShadows {
  YerooShadows._();

  static List<BoxShadow> get card => [
        BoxShadow(
          color: YerooColors.richBlack.withValues(alpha: 0.07),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];

  static List<BoxShadow> get search => [
        BoxShadow(
          color: YerooColors.richBlack.withValues(alpha: 0.14),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get dropdown => [
        BoxShadow(
          color: YerooColors.richBlack.withValues(alpha: 0.22),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];

  static List<BoxShadow> get activeCategory => [
        BoxShadow(
          color: YerooColors.vividYellow.withValues(alpha: 0.35),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];
}

class YerooTypography {
  YerooTypography._();

  static const TextStyle brandPrimary = TextStyle(
    color: YerooColors.white,
    fontSize: 15,
    fontWeight: FontWeight.w800,
    height: 1.05,
  );

  static const TextStyle brandAccent = TextStyle(
    color: YerooColors.vividYellow,
    fontSize: 15,
    fontWeight: FontWeight.w800,
    height: 1.05,
  );

  static const TextStyle greetingBase = TextStyle(
    color: YerooColors.white,
    fontSize: 30,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
    height: 1.15,
  );

  static const TextStyle greetingHighlight = TextStyle(
    color: YerooColors.vividYellow,
    fontSize: 30,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
    height: 1.15,
  );

  static const TextStyle greetingSubtitle = TextStyle(
    color: Color(0xD9FFFFFF),
    fontSize: 14,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle sectionTitle = TextStyle(
    color: YerooColors.richBlack,
    fontSize: 18,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.2,
  );

  static const TextStyle cardTitle = TextStyle(
    color: YerooColors.richBlack,
    fontSize: 15,
    fontWeight: FontWeight.w800,
  );

  static const TextStyle cardSubtitle = TextStyle(
    color: YerooColors.mutedOnLight,
    fontSize: 12,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle buttonLabel = TextStyle(
    color: YerooColors.richBlack,
    fontSize: 14,
    fontWeight: FontWeight.w800,
  );

  static const TextStyle caption = TextStyle(
    color: YerooColors.mutedOnLight,
    fontSize: 11,
    fontWeight: FontWeight.w500,
  );
}

class YerooTheme {
  YerooTheme._();

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: YerooColors.vividYellow,
      scaffoldBackgroundColor: YerooColors.richBlack,
      colorScheme: const ColorScheme.dark(
        primary: YerooColors.vividYellow,
        secondary: YerooColors.vividYellow,
        surface: YerooColors.darkSurface,
        error: YerooColors.vividYellow,
        onPrimary: YerooColors.richBlack,
        onSecondary: YerooColors.richBlack,
        onSurface: YerooColors.white,
        onError: YerooColors.richBlack,
      ),
      textTheme: ThemeData.dark().textTheme.copyWith(
        displayLarge: const TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          color: YerooColors.white,
        ),
        titleLarge: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: YerooColors.white,
        ),
        bodyLarge: const TextStyle(
          fontSize: 16,
          color: YerooColors.white,
        ),
        bodyMedium: const TextStyle(
          fontSize: 14,
          color: YerooColors.mutedOnDark,
        ),
        labelLarge: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: YerooColors.richBlack,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: YerooColors.richBlack,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        iconTheme: IconThemeData(color: YerooColors.white),
        titleTextStyle: TextStyle(
          color: YerooColors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: YerooColors.darkElevated,
        contentTextStyle: TextStyle(
          color: YerooColors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: YerooColors.vividYellow,
          foregroundColor: YerooColors.richBlack,
          minimumSize: const Size(double.infinity, 52),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(YerooRadius.pill),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: YerooColors.darkSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: YerooSpacing.xl,
          vertical: YerooSpacing.lg,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(YerooRadius.lg),
          borderSide: const BorderSide(color: YerooColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(YerooRadius.lg),
          borderSide: const BorderSide(color: YerooColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(YerooRadius.lg),
          borderSide: const BorderSide(color: YerooColors.vividYellow, width: 2),
        ),
        labelStyle: const TextStyle(color: YerooColors.mutedOnDark),
        hintStyle: const TextStyle(color: YerooColors.mutedOnDark),
        prefixIconColor: YerooColors.mutedOnDark,
      ),
      cardTheme: CardThemeData(
        color: YerooColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(YerooRadius.lg),
          side: const BorderSide(color: YerooColors.darkBorder),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: YerooColors.darkElevated,
        selectedColor: YerooColors.vividYellow,
        labelStyle: const TextStyle(
          color: YerooColors.white,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: const TextStyle(
          color: YerooColors.richBlack,
          fontWeight: FontWeight.w700,
        ),
        side: const BorderSide(color: YerooColors.darkBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(YerooRadius.xxl),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: YerooColors.richBlack,
        selectedItemColor: YerooColors.vividYellow,
        unselectedItemColor: YerooColors.white.withValues(alpha: 0.78),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      dividerColor: YerooColors.darkBorder,
      dividerTheme: const DividerThemeData(
        color: YerooColors.darkBorder,
        thickness: 0.6,
      ),
    );
  }
}

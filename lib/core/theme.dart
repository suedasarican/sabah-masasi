import 'package:material_ui/material_ui.dart';

/// Uygulamanın renk paleti: krem, kâğıt, espresso ve adaçayı tonları.
///
/// Sakin bir sabah masası hissi vermek için düşük kontrastlı, sıcak
/// renkler seçildi. Tüm ekranlar renkleri buradan alır.
abstract final class AppColors {
  static const cream = Color(0xFFF6F0E6);
  static const paper = Color(0xFFFBF8F2);
  static const espresso = Color(0xFF4A3426);
  static const coffee = Color(0xFF7B5B45);
  static const latte = Color(0xFFD9C3A5);
  static const foam = Color(0xFFEFE4D3);
  static const sage = Color(0xFF8FA58B);
  static const sageDark = Color(0xFF5F7A5C);
  static const sageLight = Color(0xFFDDE6D9);
  static const terracotta = Color(0xFFC97B5A);
  static const ink = Color(0xFF2E241D);
  static const muted = Color(0xFF8A7B6E);
  static const error = Color(0xFFB5523B);

  /// Kahve köşesindeki çini fincanın İznik mavisi.
  static const cini = Color(0xFF3F6A86);

  /// Yaldızlı fincanın altın kenarı.
  static const gold = Color(0xFFB8913A);

  /// Kraft kâğıt bardak.
  static const kraft = Color(0xFFC9A57C);
}

abstract final class AppFonts {
  /// Başlıklar için serif yazı tipi (kâğıt / kitap hissi).
  static const serif = 'Lora';

  /// Gövde metinleri için yuvarlak hatlı, okunaklı yazı tipi.
  static const sans = 'Nunito';
}

ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.espresso,
    onPrimary: AppColors.paper,
    primaryContainer: AppColors.latte,
    onPrimaryContainer: AppColors.ink,
    secondary: AppColors.sageDark,
    onSecondary: AppColors.paper,
    secondaryContainer: AppColors.sageLight,
    onSecondaryContainer: AppColors.ink,
    tertiary: AppColors.terracotta,
    onTertiary: AppColors.paper,
    error: AppColors.error,
    onError: AppColors.paper,
    surface: AppColors.paper,
    onSurface: AppColors.ink,
    surfaceContainerHighest: AppColors.foam,
    surfaceContainerHigh: AppColors.foam,
    surfaceContainer: AppColors.cream,
    surfaceContainerLow: AppColors.paper,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.latte,
    outlineVariant: AppColors.foam,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: AppFonts.sans,
    scaffoldBackgroundColor: AppColors.cream,
  );

  TextStyle serif(TextStyle? s, {FontWeight weight = FontWeight.w600}) =>
      (s ?? const TextStyle()).copyWith(
        fontFamily: AppFonts.serif,
        fontWeight: weight,
        color: AppColors.ink,
      );

  final text = base.textTheme;
  return base.copyWith(
    textTheme: text.copyWith(
      displaySmall: serif(text.displaySmall),
      headlineLarge: serif(text.headlineLarge),
      headlineMedium: serif(text.headlineMedium),
      headlineSmall: serif(text.headlineSmall),
      titleLarge: serif(text.titleLarge),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.cream,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: AppFonts.serif,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.paper,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.foam),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.paper,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.latte),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.latte),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.espresso, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: AppFonts.sans,
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        foregroundColor: AppColors.espresso,
        side: const BorderSide(color: AppColors.latte),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.paper,
      indicatorColor: AppColors.latte,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.paper,
      selectedColor: AppColors.latte,
      side: const BorderSide(color: AppColors.latte),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.espresso,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.foam),
  );
}

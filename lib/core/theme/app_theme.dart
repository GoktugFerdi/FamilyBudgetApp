import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum AppThemeType {
  midnightBlue,
  maroon,
  marbleWhite,
  royalPearl,
  baroqueMoss,
  oceanBlue,
  emeraldGreen,
}

class AppTheme {
  // Gece Mavisi (Midnight Blue — Private Banking Obsidian & Champagne)
  static const Color _midnightPrimary = Color(0xFFD8AE5E);
  static const Color _midnightBackground = Color(0xFF0B0D12);
  static const Color _midnightSurface = Color(0xFF141720);

  // Bordo (Maroon — Velvet Burgundy & Rose Gold)
  static const Color _maroonPrimary = Color(0xFFE29578);
  static const Color _maroonBackground = Color(0xFF16090C);
  static const Color _maroonSurface = Color(0xFF231015);

  // Mermer Beyazı (Marble White — Editorial Monochrome Stone)
  static const Color _marblePrimary = Color(0xFFF2EFE9);
  static const Color _marbleBackground = Color(0xFF111113);
  static const Color _marbleSurface = Color(0xFF1B1C20);

  // Kraliyet İncisi (Royal Pearl — Warm Paper Alabaster & Antique Bronze)
  static const Color _royalPrimary = Color(0xFF8C5E1A);
  static const Color _royalBackground = Color(0xFFF5F1E8);
  static const Color _royalSurface = Color(0xFFFFFEFA);

  // Barok Yosun (Baroque Moss — Deep Botanical Pine & Warm Sage)
  static const Color _baroquePrimary = Color(0xFF8CC099);
  static const Color _baroqueBackground = Color(0xFF0E1512);
  static const Color _baroqueSurface = Color(0xFF17221C);

  // Okyanus Mavisi (Ocean Blue — Ceramic Mist & Aegean Petrol)
  static const Color _oceanPrimary = Color(0xFF0B4F6C);
  static const Color _oceanBackground = Color(0xFFEEF3F6);
  static const Color _oceanSurface = Color(0xFFFFFFFF);

  // Zümrüt Yeşili (Emerald Green — Botanical Linen & Forest Pine)
  static const Color _emeraldPrimary = Color(0xFF146C43);
  static const Color _emeraldBackground = Color(0xFFF1F6F3);
  static const Color _emeraldSurface = Color(0xFFFFFFFF);

  // Özgün Editoryal Bankacılık Pigmentleri (Tailwind varsayılanları kullanılmaz)
  static const Color incomeColor = Color(0xFF168A5F); // Derin Adaçayı Yeşili
  static const Color expenseColor = Color(0xFFD14343); // Sıcak Kiremit Kırmızısı
  static const Color debtColor = Color(0xFFC9821E); // Yanık Kehribar
  static const Color investmentColor = Color(0xFF2B5EA7); // Editoryal Kobalt

  // Tema renk erişimi için kısa alanlar
  static const Color midnightBlue = _midnightPrimary;
  static const Color maroon = _maroonPrimary;
  static const Color marbleWhite = _marblePrimary;
  static const Color royalPearl = _royalPrimary;
  static const Color baroqueMoss = _baroquePrimary;
  static const Color oceanBlue = _oceanPrimary;
  static const Color emeraldGreen = _emeraldPrimary;

  /// Para birimi ve sayısal metrikler için hizalı (tabular) rakam stili.
  static TextStyle tabularStyle({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Kart ve yüzey kenarlıkları için tema uyumlu ince çizgi rengi.
  static Color hairlineBorder(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.07);
  }

  static ThemeData getTheme(AppThemeType type) {
    switch (type) {
      case AppThemeType.midnightBlue:
        return _buildTheme(
          _midnightPrimary,
          _midnightBackground,
          _midnightSurface,
          Brightness.dark,
        );
      case AppThemeType.maroon:
        return _buildTheme(
          _maroonPrimary,
          _maroonBackground,
          _maroonSurface,
          Brightness.dark,
        );
      case AppThemeType.marbleWhite:
        return _buildTheme(
          _marblePrimary,
          _marbleBackground,
          _marbleSurface,
          Brightness.dark,
        );
      case AppThemeType.royalPearl:
        return _buildTheme(
          _royalPrimary,
          _royalBackground,
          _royalSurface,
          Brightness.light,
        );
      case AppThemeType.baroqueMoss:
        return _buildTheme(
          _baroquePrimary,
          _baroqueBackground,
          _baroqueSurface,
          Brightness.dark,
        );
      case AppThemeType.oceanBlue:
        return _buildTheme(
          _oceanPrimary,
          _oceanBackground,
          _oceanSurface,
          Brightness.light,
        );
      case AppThemeType.emeraldGreen:
        return _buildTheme(
          _emeraldPrimary,
          _emeraldBackground,
          _emeraldSurface,
          Brightness.light,
        );
    }
  }

  static TextTheme _safeTextTheme(TextTheme base) {
    try {
      // Binding başlatılmamış saf birim testlerinde GoogleFonts async hata
      // fırlatmasın diye önce WidgetsBinding varlığını doğrula.
      WidgetsBinding.instance;
      return GoogleFonts.plusJakartaSansTextTheme(base);
    } catch (_) {
      return base;
    }
  }

  static ThemeData _buildTheme(
    Color primary,
    Color background,
    Color surface,
    Brightness brightness,
  ) {
    final isDark = brightness == Brightness.dark;
    final onPrimary =
        ThemeData.estimateBrightnessForColor(primary) == Brightness.dark
            ? Colors.white
            : const Color(0xFF0F172A);
    final onSurface = isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A);
    final onSurfaceVariant =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.07);

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      surface: surface,
      onSurface: onSurface,
      onSurfaceVariant: onSurfaceVariant,
    );

    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
    );

    final textTheme = _safeTextTheme(baseTheme.textTheme).apply(
      bodyColor: onSurface,
      displayColor: onSurface,
    );

    return baseTheme.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: onSurface, size: 22),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: onSurface,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.black.withValues(alpha: 0.035),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: primary.withValues(alpha: isDark ? 0.22 : 0.14),
        side: BorderSide(color: borderColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        labelStyle: TextStyle(
          color: onSurface,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        checkmarkColor: primary,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          side: WidgetStatePropertyAll(BorderSide(color: borderColor)),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return primary.withValues(alpha: isDark ? 0.24 : 0.14);
            }
            return surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return isDark ? Colors.white : primary;
            }
            return onSurfaceVariant;
          }),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: primary.withValues(alpha: isDark ? 0.22 : 0.14),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: primary, size: 24);
          }
          return IconThemeData(color: onSurfaceVariant, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              color: isDark ? Colors.white : primary,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            );
          }
          return TextStyle(
            color: onSurfaceVariant,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          );
        }),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: borderColor),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}

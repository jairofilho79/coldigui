import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_typography.dart';
import 'brand_fade_page_transitions_builder.dart';
import 'color_extensions.dart';

/// Tema Material 3 — paleta Coletânea Digital (§6 MAPEAMENTO).
///
/// Configura tipografia Open Sans default, chips pill, inputs com borda gold
/// e cards creme. Consumido por [ColdiguiApp] via `theme: AppTheme.light`.
abstract final class AppTheme {
  static const double _borderRadius = 8;
  static const double _chipRadius = 24;

  /// Estilo da status bar e navigation bar: texto e ícones brancos sobre o
  /// fundo escuro do app, mesmo nas telas sem [AppBar] (ex.: iPad com sidebar).
  static const SystemUiOverlayStyle systemUiOverlayStyle =
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarBrightness: Brightness.dark,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.light,
      );

  /// Tema claro padrão do app.
  static final ThemeData light = _buildLight();

  static ThemeData _buildLight() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.title,
      onPrimary: AppColors.textLight,
      secondary: AppColors.gold,
      onSecondary: AppColors.title,
      surface: AppColors.card,
      onSurface: AppColors.title,
      error: AppColors.title,
      onError: AppColors.textLight,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTypography.sansFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      // Transição própria em vez da da plataforma: na web o
      // `defaultTargetPlatform` é macOS/iOS em Mac e iPad e o Cupertino slide
      // animava o shell inteiro a cada push/pop e a cada troca de louvor no
      // leitor (auditoria P7). Ver [BrandFadePageTransitionsBuilder].
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: const BrandFadePageTransitionsBuilder(),
        },
      ),
      // Flutuante também para os `SnackBar` montados direto (fora de
      // `showAppSnackbar`) — mesma família visual (auditoria P8).
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      textTheme: AppTypography.textTheme(AppColors.title),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textLight,
        systemOverlayStyle: systemUiOverlayStyle,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: AppTypography.displayPlcpg,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.gold,
        thickness: 1,
        space: 1,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.card,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: AppColors.gold, width: 2),
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        hintStyle: AppTypography.hint(italic: true),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_borderRadius),
          borderSide: const BorderSide(color: AppColors.gold, width: 2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_borderRadius),
          borderSide: const BorderSide(color: AppColors.gold, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_borderRadius),
          borderSide: const BorderSide(color: AppColors.goldLight, width: 2),
        ),
        labelStyle: AppTypography.body.copyWith(
          color: AppColors.title.withValues(alpha: 0.75),
        ),
        floatingLabelStyle: AppTypography.label.copyWith(
          color: AppColors.title,
          fontWeight: FontWeight.w700,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.card,
        selectedColor: Color.alphaBlend(
          AppColors.gold.withValues(alpha: 0.35),
          AppColors.card,
        ),
        disabledColor: const Color(0xFF9CA3AF),
        labelStyle: AppTypography.label,
        secondaryLabelStyle: AppTypography.label.copyWith(
          color: AppColors.title,
          fontWeight: FontWeight.w600,
        ),
        deleteIconColor: AppColors.title,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_chipRadius),
        ),
        side: WidgetStateBorderSide.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? const BorderSide(color: AppColors.gold, width: 2)
              : const BorderSide(color: AppColors.title, width: 1.5),
        ),
        showCheckmark: false,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: AppTypography.body,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.card,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

// 웹(stock-dashboard-frontend) src/styles/tokens.css 라이트 테마 값을 그대로 옮겼다.
const mint = Color(0xFF00FDD7);
const mintTint = Color(0xFFD2FFF5);
const mint700 = Color(0xFF007A72);
const ink = Color(0xFF121212);
const bg = Color(0xFFF5F5F5);
const bgSoft = Color(0xFFF2F2F2);
const border = Color(0xFFEBEBEB);
const borderStrong = Color(0xFFD4D4D4);
const textTertiary = Color(0xFF6B6B6B);
const upColor = Color(0xFFD40C1A);
const downColor = Color(0xFF0068BD);
const flatColor = Color(0xFF6B6B6B);

/// 제목·로고(16px 이상에서만). 웹 --font-display.
const displayFont = 'BM HANNA Pro';

/// 종목코드·날짜·통계 숫자. 웹 --font-mono.
const mono = TextStyle(fontFamily: 'D2Coding');

ThemeData buildTheme() {
  WidgetStateProperty<Color?> whenSelected(Color on, Color? off) =>
      WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? on : off);
  final field = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: const BorderSide(color: borderStrong),
  );

  return ThemeData(
    fontFamily: 'Pretendard',
    scaffoldBackgroundColor: bg,
    colorScheme: ColorScheme.fromSeed(seedColor: mint).copyWith(
      primary: ink,
      onPrimary: Colors.white,
      secondary: mint,
      onSecondary: ink,
      secondaryContainer: mintTint,
      onSecondaryContainer: ink,
      surface: Colors.white,
      onSurface: ink,
      onSurfaceVariant: textTertiary,
      surfaceTint: Colors.transparent,
      outline: borderStrong,
      outlineVariant: border,
      error: upColor,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: mint,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(fontFamily: displayFont, fontSize: 22, color: ink),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.all(4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
          backgroundColor: ink, foregroundColor: Colors.white, shape: const StadiumBorder()),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        side: const BorderSide(color: borderStrong, width: 1.5),
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: mint700)),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: whenSelected(ink, Colors.white),
        foregroundColor: whenSelected(Colors.white, ink),
        iconColor: whenSelected(Colors.white, ink),
        side: const WidgetStatePropertyAll(BorderSide(color: borderStrong)),
      ),
    ),
    chipTheme: ChipThemeData(
      color: whenSelected(ink, bgSoft),
      labelStyle: TextStyle(color: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : ink)),
      iconTheme: const IconThemeData(color: ink, size: 18),
      side: BorderSide.none,
      shape: const StadiumBorder(),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: bgSoft,
      border: field,
      enabledBorder: field,
      focusedBorder: field.copyWith(borderSide: const BorderSide(color: ink, width: 1.5)),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: mintTint,
      surfaceTintColor: Colors.transparent,
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: ink,
      unselectedLabelColor: Color(0xFF383838), // 민트 헤더 위라 웹 --text-secondary
      indicatorColor: ink,
      labelStyle: TextStyle(fontWeight: FontWeight.w700),
    ),
    dividerTheme: const DividerThemeData(color: border),
    bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white, surfaceTintColor: Colors.transparent),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: ink),
  );
}

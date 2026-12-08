import 'package:flutter/material.dart';

// 웹(stock-dashboard-frontend) src/styles/tokens.css 값을 그대로 옮겼다.
const mint = Color(0xFF00FDD7);

/// 제목·로고(16px 이상에서만). 웹 --font-display.
const displayFont = 'BM HANNA Pro';

/// 종목코드·날짜·통계 숫자. 웹 --font-mono.
const mono = TextStyle(fontFamily: 'D2Coding');

/// 라이트·다크 테마 한 벌의 색. 웹 [data-theme='light'|'dark'] 토큰.
class _Palette {
  const _Palette({
    required this.bg,
    required this.card,
    required this.soft,
    required this.text,
    required this.text2,
    required this.text3,
    required this.border,
    required this.borderStrong,
    required this.accentText,
    required this.indicator,
    required this.focus,
    required this.header,
    required this.headerText,
    required this.headerLine,
    required this.error,
  });

  final Color bg, card, soft, text, text2, text3, border, borderStrong;
  final Color accentText, indicator, focus, header, headerText, error;
  final Color? headerLine;
}

const _light = _Palette(
  bg: Color(0xFFF5F5F5),
  card: Colors.white,
  soft: Color(0xFFF2F2F2),
  text: Color(0xFF121212),
  text2: Color(0xFF383838),
  text3: Color(0xFF6B6B6B),
  border: Color(0xFFEBEBEB),
  borderStrong: Color(0xFFD4D4D4),
  accentText: Color(0xFF007A72),
  indicator: Color(0xFFD2FFF5),
  focus: Color(0xFF121212),
  header: mint,
  headerText: Color(0xFF121212),
  headerLine: null,
  error: Color(0xFFD40C1A),
);

// 다크에서 민트 풀블리드는 눈부셔서 어두운 헤더 + 민트 하단 선(웹과 같다).
const _dark = _Palette(
  bg: Color(0xFF141414),
  card: Color(0xFF1E1E1E),
  soft: Color(0xFF2A2A2A),
  text: Color(0xFFF2F2F2),
  text2: Color(0xFFB5B5B5),
  text3: Color(0xFFA0A0A0),
  border: Color(0x14FFFFFF),
  borderStrong: Color(0x29FFFFFF),
  accentText: Color(0xFF00B5A4),
  indicator: Color(0x1F00FDD7),
  focus: mint,
  header: Color(0xFF1E1E1E),
  headerText: Color(0xFFF2F2F2),
  headerLine: mint,
  error: Color(0xFFFF7A7E),
);

/// 등락 색. 상승색 설정(빨강/녹색)과 라이트·다크에 따라 바뀐다. 웹 --c-up·--c-down·--c-flat.
class UpDownColors extends ThemeExtension<UpDownColors> {
  const UpDownColors({required this.up, required this.down, required this.flat});

  final Color up, down, flat;

  static UpDownColors of({required bool dark, required bool upGreen}) => switch ((dark, upGreen)) {
        (false, false) => const UpDownColors(up: Color(0xFFD40C1A), down: Color(0xFF0068BD), flat: Color(0xFF6B6B6B)),
        (false, true) => const UpDownColors(up: Color(0xFF0B7A44), down: Color(0xFFD40C1A), flat: Color(0xFF6B6B6B)),
        (true, false) => const UpDownColors(up: Color(0xFFFF5A5F), down: Color(0xFF3DA5FF), flat: Color(0xFFA0A0A0)),
        (true, true) => const UpDownColors(up: Color(0xFF3DD68C), down: Color(0xFFFF5A5F), flat: Color(0xFFA0A0A0)),
      };

  @override
  UpDownColors copyWith({Color? up, Color? down, Color? flat}) =>
      UpDownColors(up: up ?? this.up, down: down ?? this.down, flat: flat ?? this.flat);

  @override
  UpDownColors lerp(UpDownColors? other, double t) => other == null
      ? this
      : UpDownColors(
          up: Color.lerp(up, other.up, t)!,
          down: Color.lerp(down, other.down, t)!,
          flat: Color.lerp(flat, other.flat, t)!,
        );
}

/// 등락 부호에 맞는 색. 색만으로 구분하지 않도록 화면에는 항상 ▲▼ 기호를 함께 쓴다.
Color changeColor(BuildContext context, num v) {
  final c = Theme.of(context).extension<UpDownColors>()!;
  return v > 0 ? c.up : v < 0 ? c.down : c.flat;
}

/// 보조 글자색(웹 --text-tertiary).
Color muted(BuildContext context) => Theme.of(context).colorScheme.onSurfaceVariant;

ThemeData buildTheme({required bool dark, required bool upGreen}) {
  final p = dark ? _dark : _light;
  final brightness = dark ? Brightness.dark : Brightness.light;
  WidgetStateProperty<Color?> whenSelected(Color on, Color? off) =>
      WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? on : off);
  final field = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: p.borderStrong),
  );

  return ThemeData(
    brightness: brightness,
    fontFamily: 'Pretendard',
    scaffoldBackgroundColor: p.bg,
    extensions: [UpDownColors.of(dark: dark, upGreen: upGreen)],
    colorScheme: ColorScheme.fromSeed(seedColor: mint, brightness: brightness).copyWith(
      // 웹 .btn-primary: 글자색 배경 + 카드색 글자(라이트는 검정 버튼, 다크는 흰 버튼).
      primary: p.text,
      onPrimary: p.card,
      secondary: mint,
      onSecondary: const Color(0xFF121212),
      secondaryContainer: p.indicator,
      onSecondaryContainer: p.text,
      surface: p.card,
      onSurface: p.text,
      onSurfaceVariant: p.text3,
      surfaceTint: Colors.transparent,
      outline: p.borderStrong,
      outlineVariant: p.border,
      error: p.error,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.header,
      foregroundColor: p.headerText,
      surfaceTintColor: Colors.transparent,
      shape: p.headerLine == null ? null : Border(bottom: BorderSide(color: p.headerLine!, width: 3)),
      titleTextStyle: TextStyle(fontFamily: displayFont, fontSize: 22, color: p.headerText),
    ),
    cardTheme: CardThemeData(
      color: p.card,
      elevation: 0,
      margin: const EdgeInsets.all(4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: p.border)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(backgroundColor: p.text, foregroundColor: p.card, shape: const StadiumBorder()),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.text,
        side: BorderSide(color: p.borderStrong, width: 1.5),
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: p.accentText)),
    floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: p.text, foregroundColor: p.card),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: whenSelected(p.text, p.card),
        foregroundColor: whenSelected(p.card, p.text),
        iconColor: whenSelected(p.card, p.text),
        side: WidgetStatePropertyAll(BorderSide(color: p.borderStrong)),
      ),
    ),
    chipTheme: ChipThemeData(
      color: whenSelected(p.text, p.soft),
      labelStyle: TextStyle(
          color: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? p.card : p.text)),
      iconTheme: IconThemeData(color: p.text, size: 18),
      side: BorderSide.none,
      shape: const StadiumBorder(),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.soft,
      border: field,
      enabledBorder: field,
      focusedBorder: field.copyWith(borderSide: BorderSide(color: p.focus, width: 1.5)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.card,
      indicatorColor: p.indicator,
      surfaceTintColor: Colors.transparent,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: p.headerText,
      unselectedLabelColor: dark ? p.text3 : p.text2, // 라이트는 민트 헤더 위라 --text-secondary
      indicatorColor: dark ? mint : p.headerText,
      labelStyle: const TextStyle(fontWeight: FontWeight.w700),
    ),
    dividerTheme: DividerThemeData(color: p.border),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.card, surfaceTintColor: Colors.transparent),
    dialogTheme: DialogThemeData(backgroundColor: p.card, surfaceTintColor: Colors.transparent),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.text),
  );
}

import 'package:flutter/material.dart';

/// Design tokens. Use `MM.of(context)` to get the palette for the active theme.
class MM {
  final Color bg, s1, s2, bd, tx, mu;
  const MM({required this.bg, required this.s1, required this.s2, required this.bd, required this.tx, required this.mu});

  static const ac = Color(0xFF7C7BFF);
  static const ac2 = Color(0xFF4CC3FF);
  static const ok = Color(0xFF3ECF8E);
  static const wa = Color(0xFFF5B04C);
  static const er = Color(0xFFFF6B6B);

  static const dark = MM(bg: Color(0xFF0E0F13), s1: Color(0xFF15171D), s2: Color(0xFF1B1E26), bd: Color(0xFF262A35), tx: Color(0xFFE8EAF0), mu: Color(0xFF8B91A3));
  static const light = MM(bg: Color(0xFFF4F5F8), s1: Color(0xFFFFFFFF), s2: Color(0xFFEEF0F5), bd: Color(0xFFDFE2EA), tx: Color(0xFF161820), mu: Color(0xFF6B7186));

  static MM of(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? dark : light;
}

ThemeData buildTheme(Brightness b) {
  final c = b == Brightness.dark ? MM.dark : MM.light;
  final base = ThemeData(brightness: b, useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: c.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: MM.ac, brightness: b).copyWith(primary: MM.ac, surface: c.s1),
    textTheme: base.textTheme.apply(bodyColor: c.tx, displayColor: c.tx),
    dividerColor: c.bd,
    snackBarTheme: SnackBarThemeData(backgroundColor: c.s2, contentTextStyle: TextStyle(color: c.tx)),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: c.s1, indicatorColor: MM.ac.withAlpha(60)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.s2,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.bd)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.bd)),
    ),
  );
}

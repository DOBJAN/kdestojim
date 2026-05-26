import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static final light = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF2E7D32), // tmavě zelená (les)
      brightness: Brightness.light,
    ),
    appBarTheme: const AppBarTheme(
      centerTitle: true,
      elevation: 0,
    ),
    cardTheme: const CardThemeData(
      elevation: 4,
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
  );
}

/// Barvy druhů pozemků dle barevné legendy (CLAUDE.md)
class LandTypeColors {
  LandTypeColors._();

  static const ornaPůda = Color(0xFFD4A843);           // okrová / světle hnědá
  static const trvalyTravniPorost = Color(0xFF90C95F);    // světle zelená
  static const lesniPozemek = Color(0xFF2E7D32);          // tmavě zelená
  static const zahrada = Color(0xFFAFCA40);               // žlutozelená
  static const zastavenaPlochaNadv = Color(0xFF9E9E9E);   // šedá / cihlová
  static const vodniPlocha = Color(0xFF42A5F5);           // modrá
  static const ostatniPlocha = Color(0xFFCFD8DC);         // světle šedá

  static const Map<int, Color> byDruhKod = {
    2: ornaPůda,
    4: zahrada,
    5: zahrada,             // ovocný sad
    7: trvalyTravniPorost,
    10: lesniPozemek,
    11: vodniPlocha,
    13: zastavenaPlochaNadv,
    14: ostatniPlocha,
  };

  static Color fromDruhKod(int? kod) {
    if (kod == null) return ostatniPlocha;
    return byDruhKod[kod] ?? ostatniPlocha;
  }
}

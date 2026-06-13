import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // 1. Cores Principais (Dark Theme Premium) (fundo do app)
  static const Color backgroundDark = Color(0xFF1E293B);
  // 2. Midnight Blue Azul mais claro (Para Cartões e TextFields)
  static const Color surfaceDark = Color(0xFF334155);
  // 3. Cyber Orange (Botões e Destaques)
  static const Color accentPrimary = Color(0xFFFF5A1F);
  // 4. Cinza claro (Quase branco)
  static const Color textLight = Color(0xFFF8FAFC);
  // 5. Vermelho para erros
  static const Color errorColor = Color(0xFFEF4444);

  // 2. Configuração Global do Tema Escuro
  static ThemeData get darkTheme {
    return ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: backgroundDark,
      primaryColor: accentPrimary,
      colorScheme: const ColorScheme.dark(
        primary: accentPrimary,
        secondary: accentPrimary,
        surface: surfaceDark,
        error: errorColor,
      ),
      // 3. Tipografia (Inter) já pintada de branco!
      textTheme: GoogleFonts.interTextTheme(
        ThemeData.dark().textTheme,
      ).apply(bodyColor: textLight, displayColor: textLight),
      // 4. Estilo Global dos Botões
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentPrimary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
      ),
      // 5. Estilo Global dos Inputs (TextFields)
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor:
            surfaceDark, // Fundo do input levemente mais claro que a tela
        hintStyle: const TextStyle(color: Colors.grey),
        prefixIconColor: accentPrimary,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accentPrimary, width: 2),
        ),
      ),
    );
  }
}

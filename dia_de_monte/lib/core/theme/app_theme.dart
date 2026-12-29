import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dia_de_monte/core/models/reserva_model.dart';

/// Los mismos colores que la web de administración.
abstract final class Paleta {
  static const tinta = Color(0xFF17191A);
  static const tinta2 = Color(0xFF5E6365);
  static const linea = Color(0xFFE4E6E6);
  static const borde = Color(0xFFC9CCCD);
  static const suave = Color(0xFFF5F6F6);
  static const naranja = Color(0xFFD8400A);
  static const naranjaOscuro = Color(0xFFB53406);
  static const verde = Color(0xFF2C6636);
  static const azul = Color(0xFF1F5673);
  static const ambar = Color(0xFF855100);
  static const rojo = Color(0xFFB3261E);

  /// Cada tipo de jornada tiene siempre el mismo color, aquí y en el calendario de la web.
  static Color jornada(TipoReserva? tipo) => switch (tipo) {
        TipoReserva.monteria => naranjaOscuro,
        TipoReserva.rececho => azul,
        TipoReserva.visita => verde,
        null => tinta2,
      };
}

const _titulo = TextStyle(
  fontFamily: 'InstrumentSans',
  fontWeight: FontWeight.w600,
  color: Paleta.tinta,
  height: 1.2,
);

abstract final class Textos {
  static final pantalla = _titulo.copyWith(fontSize: 28, letterSpacing: -0.7);
  static final titulo = _titulo.copyWith(fontSize: 22, letterSpacing: -0.4);
  static final seccion = _titulo.copyWith(fontSize: 19, letterSpacing: -0.3);
  static const fuerte = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
  static const suave = TextStyle(fontSize: 15, color: Paleta.tinta2);
  static const error = TextStyle(fontSize: 15, color: Paleta.rojo);

  /// Lo que corre prisa: la última plaza, una reserva sin confirmar.
  static const urgente = TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Paleta.naranjaOscuro);
}

ThemeData temaDiaDeMonte() {
  OutlineInputBorder borde(Color color, [double ancho = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: color, width: ancho),
      );
  const boton = TextStyle(
      fontFamily: 'InstrumentSans', fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0);
  const relleno = EdgeInsets.symmetric(horizontal: 22);

  return ThemeData(
    useMaterial3: true,
    fontFamily: 'InstrumentSans',
    scaffoldBackgroundColor: Colors.white,
    splashFactory: InkSparkle.splashFactory,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Paleta.naranja,
      primary: Paleta.naranja,
      onPrimary: Colors.white,
      error: Paleta.rojo,
      surface: Colors.white,
      onSurface: Paleta.tinta,
      onSurfaceVariant: Paleta.tinta2,
      outline: Paleta.borde,
      outlineVariant: Paleta.linea,
    ),
    // Material separa las letras pensando en Roboto; esta fuente no lo necesita.
    textTheme: const TextTheme(
      bodyLarge: TextStyle(fontSize: 16, letterSpacing: 0),
      bodyMedium: TextStyle(fontSize: 16, height: 1.4, letterSpacing: 0),
      bodySmall: TextStyle(fontSize: 14, letterSpacing: 0),
      titleMedium: TextStyle(letterSpacing: 0),
      titleSmall: TextStyle(letterSpacing: 0),
      labelLarge: TextStyle(fontSize: 16, letterSpacing: 0),
      labelMedium: TextStyle(letterSpacing: 0),
      labelSmall: TextStyle(letterSpacing: 0),
    ),
    dividerTheme: const DividerThemeData(color: Paleta.linea, space: 1, thickness: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      titleSpacing: 4,
      titleTextStyle: Textos.titulo,
    ),
    inputDecorationTheme: InputDecorationTheme(
      hintStyle: const TextStyle(color: Paleta.tinta2),
      labelStyle: const TextStyle(color: Paleta.tinta2),
      floatingLabelStyle: const TextStyle(color: Paleta.tinta),
      prefixIconColor: Paleta.tinta2,
      suffixIconColor: Paleta.tinta2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: borde(Paleta.borde),
      enabledBorder: borde(Paleta.borde),
      focusedBorder: borde(Paleta.tinta, 2),
      errorBorder: borde(Paleta.rojo),
      focusedErrorBorder: borde(Paleta.rojo, 2),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: Paleta.naranja,
        foregroundColor: Colors.white,
        disabledBackgroundColor: Paleta.linea,
        disabledForegroundColor: Paleta.tinta2,
        elevation: 0,
        padding: relleno,
        minimumSize: const Size(0, 50),
        shape: const StadiumBorder(),
        textStyle: boton,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Paleta.tinta,
        side: const BorderSide(color: Paleta.borde),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        minimumSize: const Size(0, 44),
        shape: const StadiumBorder(),
        textStyle: boton.copyWith(fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Paleta.tinta,
        minimumSize: const Size(0, 44),
        textStyle: boton.copyWith(fontSize: 15, decoration: TextDecoration.underline),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      height: 64,
      iconTheme: WidgetStateProperty.resolveWith((estados) => IconThemeData(
            size: 25,
            color: estados.contains(WidgetState.selected) ? Paleta.naranja : Paleta.tinta2,
          )),
      labelTextStyle: WidgetStateProperty.resolveWith((estados) => TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: estados.contains(WidgetState.selected) ? Paleta.naranjaOscuro : Paleta.tinta2,
          )),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Paleta.tinta,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
      contentTextStyle: TextStyle(fontFamily: 'InstrumentSans', fontSize: 15, color: Colors.white),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: Paleta.tinta,
      inactiveTrackColor: Paleta.linea,
      thumbColor: Paleta.tinta,
      activeTickMarkColor: Colors.transparent,
      inactiveTickMarkColor: Colors.transparent,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      headerHeadlineStyle: Textos.pantalla,
      confirmButtonStyle: TextButton.styleFrom(foregroundColor: Paleta.naranjaOscuro),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    popupMenuTheme: const PopupMenuThemeData(color: Colors.white, surfaceTintColor: Colors.transparent),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: Textos.seccion,
    ),
  );
}

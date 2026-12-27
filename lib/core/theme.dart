import 'package:material_ui/material_ui.dart';

ThemeData appTheme(Brightness brightness) => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF1565C0),
    brightness: brightness,
  ),
);

/// Colori delle tessere: tutti leggibili con il testo bianco (contrasto
/// almeno 4,5:1). L'ordine è salvato nel database: aggiungere solo in fondo.
const cardColors = <({String name, Color color})>[
  (name: 'Blu', color: Color(0xFF1565C0)),
  (name: 'Rosso', color: Color(0xFFC62828)),
  (name: 'Verde', color: Color(0xFF2E7D32)),
  (name: 'Viola', color: Color(0xFF6A1B9A)),
  (name: 'Marrone', color: Color(0xFF6D4C41)),
  (name: 'Petrolio', color: Color(0xFF00695C)),
  (name: 'Magenta', color: Color(0xFFAD1457)),
  (name: 'Grigio', color: Color(0xFF455A64)),
];

Color cardColor(int index) => cardColors[index % cardColors.length].color;

import 'package:material_ui/material_ui.dart';

/// The three cities Uni-versal covers. Values match the `city` column in Supabase.
enum City {
  islamabad('Islamabad', 'ISB', 'Margalla pine', 'Capital territory'),
  lahore('Lahore', 'LHR', 'Mughal brick', 'Punjab'),
  multan('Multan', 'MUL', 'Kashi tile', 'South Punjab');

  const City(this.label, this.code, this.material, this.region);

  final String label;
  final String code;

  /// The local craft the accent colour is drawn from.
  final String material;
  final String region;

  static City? fromLabel(String? value) {
    if (value == null) return null;
    for (final c in City.values) {
      if (c.label.toLowerCase() == value.toLowerCase()) return c;
    }
    return null;
  }

  /// Accent for the city, tuned per brightness for contrast on paper / night.
  Color accent(Brightness b) => switch (this) {
    City.islamabad => b == Brightness.light ? const Color(0xFF24503C) : const Color(0xFF8DBA9E),
    City.lahore => b == Brightness.light ? const Color(0xFF8A2E23) : const Color(0xFFE08A78),
    City.multan => b == Brightness.light ? const Color(0xFF1F4E79) : const Color(0xFF86B1DA),
  };

  /// A soft wash of the accent, used behind generated covers.
  Color wash(Brightness b) => switch (this) {
    City.islamabad => b == Brightness.light ? const Color(0xFFDCE3D6) : const Color(0xFF1C2620),
    City.lahore => b == Brightness.light ? const Color(0xFFEBD8CC) : const Color(0xFF2A1C18),
    City.multan => b == Brightness.light ? const Color(0xFFD6DFE6) : const Color(0xFF18212A),
  };
}

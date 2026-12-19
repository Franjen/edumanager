/// Representación independiente de los widgets y del transporte HTTP.
class Academia {
  final Map<String, String> alumnos, materias;
  final Map<String, List<String>> grupos;
  Academia(this.alumnos, this.materias, this.grupos);
  Map<String, dynamic> toJson() => {
    'alumnos': alumnos,
    'materias': materias,
    'grupos': grupos,
  };
  factory Academia.fromJson(Map<String, dynamic> json) {
    Map<String, String> catalogo(String clave) {
      final valor = json[clave];
      if (valor is! Map<String, dynamic> ||
          valor.entries.any(
            (e) =>
                e.key.trim().isEmpty ||
                e.value is! String ||
                (e.value as String).trim().isEmpty,
          )) {
        throw FormatException('Catálogo inválido: $clave');
      }
      return Map<String, String>.from(valor);
    }

    final a = catalogo('alumnos'), m = catalogo('materias');
    final g = json['grupos'];
    if (g is! Map<String, dynamic>) {
      throw const FormatException('Grupos inválidos');
    }
    final grupos = <String, List<String>>{};
    for (final e in g.entries) {
      final lista = e.value;
      if (!m.containsKey(e.key) ||
          lista is! List ||
          lista.any((id) => id is! String || !a.containsKey(id))) {
        throw FormatException('Inscripción inválida en ${e.key}');
      }
      grupos[e.key] = List<String>.from(lista).toSet().toList()..sort();
    }
    return Academia(a, m, grupos);
  }
}

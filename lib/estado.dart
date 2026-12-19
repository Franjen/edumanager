import 'package:flutter/foundation.dart';

/// El código identifica el registro aunque cambie su nombre.
class Catalogo extends ChangeNotifier {
  Catalogo(this._datos);
  final Map<String, String> _datos;
  Map<String, String> get datos => Map.unmodifiable(_datos);
  void guardar(String id, String nombre) {
    if (id.trim().isEmpty || nombre.trim().isEmpty) throw ArgumentError();
    _datos[id.trim()] = nombre.trim();
    notifyListeners();
  }

  void eliminar(String id) {
    _datos.remove(id);
    notifyListeners();
  }
}

class Alumnos extends Catalogo {
  Alumnos()
    : super({
        'A001': 'Juan Pérez',
        'A002': 'María García',
        'A003': 'Carlos Ruiz',
      });
}

class Materias extends Catalogo {
  Materias() : super({'MAT-202': 'Matemáticas II', 'INF-101': 'Programación'});
}

/// Conserva las selecciones y descarta referencias eliminadas.
class Cursos extends ChangeNotifier {
  final _grupos = <String, Set<String>>{};
  Set<String> inscritos(String id) =>
      Set.unmodifiable(_grupos[id] ?? <String>{});
  void asignar(String id, Iterable<String> alumnos) {
    _grupos[id] = alumnos.toSet();
    notifyListeners();
  }

  void sincronizar(Alumnos a, Materias m) {
    final antes = _grupos.length;
    _grupos.removeWhere((id, _) => !m.datos.containsKey(id));
    var cambio = antes != _grupos.length;
    for (final grupo in _grupos.values) {
      final n = grupo.length;
      grupo.retainAll(a.datos.keys);
      if (n != grupo.length) cambio = true;
    }
    if (cambio) notifyListeners();
  }
}

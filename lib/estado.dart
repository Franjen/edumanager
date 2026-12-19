import 'package:flutter/foundation.dart';

/// El código identifica el registro aunque cambie su nombre.
class Catalogo extends ChangeNotifier {
  Catalogo(this._datos);
  final Map<String, String> _datos;
  Map<String, String> get datos => Map.unmodifiable(_datos);
  void reemplazar(Map<String, String> valores) {
    _datos
      ..clear()
      ..addAll(valores);
    notifyListeners();
  }

  String? validarId(String id) {
    if (id.trim().isEmpty) return 'Campo obligatorio';
    return _datos.containsKey(id.trim().toUpperCase()) ? 'Ya existe' : null;
  }

  void guardar(String id, String nombre) {
    if (id.trim().isEmpty || nombre.trim().isEmpty) throw ArgumentError();
    final clave = id.trim().toUpperCase();
    if (_datos[clave] == nombre.trim()) return;
    _datos[clave] = nombre.trim();
    notifyListeners();
  }

  void eliminar(String id) {
    if (_datos.remove(id) == null) return;
    notifyListeners();
  }
}

class Alumnos extends Catalogo {
  Alumnos([Map<String, String>? inicial])
    : super(
        inicial ??
            {
              'A001': 'Juan Pérez',
              'A002': 'María García',
              'A003': 'Carlos Ruiz',
            },
      );
}

class Materias extends Catalogo {
  Materias([Map<String, String>? inicial])
    : super(
        inicial ?? {'MAT-202': 'Matemáticas II', 'INF-101': 'Programación'},
      );
}

/// Conserva las selecciones y descarta referencias eliminadas.
class Cursos extends ChangeNotifier {
  final _grupos = <String, Set<String>>{};
  Map<String, List<String>> get grupos =>
      _grupos.map((k, v) => MapEntry(k, v.toList()..sort()));
  Set<String> inscritos(String id) =>
      Set.unmodifiable(_grupos[id] ?? <String>{});
  bool get hayBorrador =>
      _materia != null && !setEquals(_seleccion, inscritos(_materia!));
  void reemplazar(Map<String, List<String>> valores, Materias materias) {
    _grupos
      ..clear()
      ..addAll(valores.map((k, v) => MapEntry(k, v.toSet())));
    if (!materias.datos.containsKey(_materia)) _materia = null;
    _seleccion = _materia == null ? {} : inscritos(_materia!).toSet();
    notifyListeners();
  }

  void asignar(String id, Iterable<String> alumnos) {
    _grupos[id] = alumnos.toSet();
    notifyListeners();
  }

  // El borrador sobrevive a la navegación hasta cambiar de materia.
  String? _materia;
  String? get materia => _materia;
  Set<String> _seleccion = {};
  Set<String> get seleccion => Set.unmodifiable(_seleccion);
  int get total => _grupos.values.fold(0, (n, g) => n + g.length);
  void elegir(String id) {
    _materia = id;
    _seleccion = inscritos(id).toSet();
    notifyListeners();
  }

  void marcar(String id, bool incluir) {
    if (_materia == null) return;
    if (incluir ? _seleccion.add(id) : _seleccion.remove(id)) notifyListeners();
  }

  void confirmar() {
    if (_materia != null) asignar(_materia!, _seleccion);
  }

  void sincronizar(Alumnos a, Materias m) {
    final antes = _grupos.length;
    _grupos.removeWhere((id, _) => !m.datos.containsKey(id));
    var cambio = antes != _grupos.length;
    if (_materia != null && !m.datos.containsKey(_materia)) {
      _materia = null;
      _seleccion.clear();
      cambio = true;
    }
    final cantidad = _seleccion.length;
    _seleccion.retainAll(a.datos.keys);
    if (cantidad != _seleccion.length) cambio = true;
    for (final grupo in _grupos.values) {
      final n = grupo.length;
      grupo.retainAll(a.datos.keys);
      if (n != grupo.length) cambio = true;
    }
    if (cambio) notifyListeners();
  }
}

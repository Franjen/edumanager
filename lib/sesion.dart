import 'dart:async';

import 'academia.dart';

import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'estado.dart';

// Solo aceptar la marca de una lectura aplicada a los modelos.
abstract interface class Versionado {
  void aceptar(Map<String, dynamic> d);
}

abstract interface class Almacen {
  Future<Map<String, dynamic>?> leer();
  Future<void> escribir(Map<String, dynamic> datos, int revision);
}

/// Controla la carga inicial y serializa las escrituras confirmadas.
class Sesion extends ChangeNotifier {
  final Almacen almacen;
  final Alumnos alumnos;
  final Materias materias;
  final Cursos cursos = Cursos();
  int revision;
  late String _ultimo;
  bool _ocupado = false, _cerrado = false;
  String estado = 'Sincronizado';
  Sesion._(this.almacen, Map<String, dynamic>? d)
    : alumnos = Alumnos(
        d == null ? null : Map<String, String>.from(d['alumnos']),
      ),
      materias = Materias(
        d == null ? null : Map<String, String>.from(d['materias']),
      ),
      revision = d?['revision'] ?? 0 {
    if (d != null) {
      for (final e in (d['grupos'] as Map).entries) {
        cursos.asignar(e.key, List<String>.from(e.value));
      }
    }
    cursos.sincronizar(alumnos, materias);
    _ultimo = jsonEncode(datos);
    for (final modelo in [alumnos, materias, cursos]) {
      modelo.addListener(_cambio);
    }
  }
  StreamSubscription<void>? _suscripcion;
  bool _aplicando = false;
  static Future<Sesion> abrir(Almacen a, {Stream<void>? pulsos}) async {
    final d = await a.leer();
    final sesion = Sesion._(
      a,
      d == null
          ? null
          : {...Academia.fromJson(d).toJson(), 'revision': d['revision']},
    );
    if (a is Versionado && d != null) {
      (a as Versionado).aceptar(d);
    }
    sesion._suscripcion = pulsos
        ?.asyncMap((_) => sesion.actualizar())
        .listen((_) {});
    return sesion;
  }

  Map<String, dynamic> get datos =>
      Academia(alumnos.datos, materias.datos, cursos.grupos).toJson();

  // Una lectura nunca debe sustituir una edición local pendiente.
  Future<void> actualizar() async {
    if (_cerrado ||
        _ocupado ||
        cursos.hayBorrador ||
        jsonEncode(datos) != _ultimo) {
      return;
    }
    _ocupado = true;
    try {
      final d = await almacen.leer();
      if (_cerrado || cursos.hayBorrador || jsonEncode(datos) != _ultimo) {
        return;
      }
      if (d != null && (d['revision'] as int) > revision) {
        final remoto = Academia.fromJson(d);
        if (almacen is Versionado) {
          (almacen as Versionado).aceptar(d);
        }
        _aplicando = true;
        alumnos.reemplazar(remoto.alumnos);
        materias.reemplazar(remoto.materias);
        cursos.reemplazar(remoto.grupos, materias);
        revision = d['revision'];
        _ultimo = jsonEncode(datos);
      }
      estado = 'Sincronizado';
    } catch (_) {
      estado = 'Lectura fallida';
    } finally {
      _aplicando = false;
      _ocupado = false;
      if (!_cerrado) {
        notifyListeners();
        await guardar();
      }
    }
  }

  void _cambio() {
    if (_aplicando) return;
    cursos.sincronizar(alumnos, materias);
    guardar();
  }

  Future<void> guardar() async {
    if (_ocupado || _cerrado || jsonEncode(datos) == _ultimo) return;
    _ocupado = true;
    estado = 'Guardando…';
    notifyListeners();
    try {
      while (!_cerrado && jsonEncode(datos) != _ultimo) {
        final copia = datos;
        await almacen.escribir(copia, revision);
        revision++;
        _ultimo = jsonEncode(copia);
      }
      estado = 'Sincronizado';
    } catch (_) {
      estado = 'Pendiente · Reintentar';
    } finally {
      _ocupado = false;
      if (!_cerrado) notifyListeners();
    }
  }

  @override
  void dispose() {
    _cerrado = true;
    _suscripcion?.cancel();
    for (final modelo in [alumnos, materias, cursos]) {
      modelo.dispose();
    }
    super.dispose();
  }
}

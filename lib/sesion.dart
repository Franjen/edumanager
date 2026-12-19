import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'estado.dart';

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
  static Future<Sesion> abrir(Almacen a) async => Sesion._(a, await a.leer());
  Map<String, dynamic> get datos => {
    'alumnos': alumnos.datos,
    'materias': materias.datos,
    'grupos': cursos.grupos,
  };
  void _cambio() {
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
    for (final modelo in [alumnos, materias, cursos]) {
      modelo.dispose();
    }
    super.dispose();
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:edumanager/academia.dart';
import 'package:edumanager/sesion.dart';
import 'package:flutter_test/flutter_test.dart';

class Nube implements Almacen {
  Map<String, dynamic>? doc;
  int escrituras = 0;
  @override
  Future<Map<String, dynamic>?> leer() async => doc;
  @override
  Future<void> escribir(Map<String, dynamic> datos, int revision) async {
    escrituras++;
    doc = {...datos, 'revision': revision + 1};
  }
}

void main() {
  final ejemplo = Academia({'A': 'María José'}, {'M': 'Física'}, {
    'M': ['A'],
  });
  test('Objeto a JSON y vuelta con tildes y matrículas', () {
    final copia = Academia.fromJson(jsonDecode(jsonEncode(ejemplo)));
    expect(copia.toJson(), ejemplo.toJson());
  });
  test('Rechaza matrículas sin alumno y nombres numéricos', () {
    expect(
      () => Academia.fromJson({
        ...ejemplo.toJson(),
        'alumnos': {'A': 45},
      }),
      throwsFormatException,
    );
    expect(
      () => Academia.fromJson({
        ...ejemplo.toJson(),
        'alumnos': <String, String>{},
      }),
      throwsFormatException,
    );
  });
  test(
    'El stream actualiza Provider sin duplicar escrituras y se cancela',
    () async {
      final db = Nube();
      final ticks = StreamController<void>();
      final s = await Sesion.abrir(db, pulsos: ticks.stream);
      db.doc = {...ejemplo.toJson(), 'revision': 1};
      ticks.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(s.alumnos.datos['A'], 'María José');
      expect(s.cursos.total, 1);
      expect(db.escrituras, 0);
      s.cursos.elegir('M');
      s.cursos.marcar('A', false);
      db.doc = {...ejemplo.toJson(), 'revision': 2};
      ticks.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(s.revision, 1);
      expect(s.cursos.seleccion, isEmpty);
      s.dispose();
      await Future<void>.delayed(Duration.zero);
      expect(ticks.hasListener, isFalse);
      await ticks.close();
    },
  );

  test(
    'Una edición durante la lectura se conserva y se envía al terminar',
    () async {
      final db = Nube();
      final s = await Sesion.abrir(db);
      db.doc = {...ejemplo.toJson(), 'revision': 2};
      final lectura = s.actualizar();
      s.alumnos.guardar('A004', 'Ana');
      await lectura;
      expect(s.alumnos.datos['A004'], 'Ana');
      expect(db.escrituras, 1);
      s.dispose();
    },
  );
}

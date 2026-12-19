import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:edumanager/firestore.dart';
import 'package:edumanager/sesion.dart';

void main() {
  test(
    'Recupera el CRUD y los cursos en otra sesión sin escribir borradores',
    () async {
      String? documento;
      int n = 0;
      final cliente = MockClient((r) async {
        if (r.url.host == 'identitytoolkit.googleapis.com') {
          return http.Response(
            '{"idToken":"token","localId":"usuario","refreshToken":"r"}',
            200,
          );
        }
        expect(r.headers['Authorization'], 'Bearer token');
        expect(r.url.path.endsWith('/academias/usuario'), isTrue);
        if (r.method == 'GET') {
          return http.Response(
            documento ?? '{}',
            documento == null ? 404 : 200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        expect(r.method, 'PATCH');
        expect(
          r.url.queryParameters,
          n == 0
              ? {'currentDocument.exists': 'false'}
              : {'currentDocument.updateTime': 'v$n'},
        );
        n++;
        documento = jsonEncode({
          ...jsonDecode(r.body) as Map,
          'updateTime': 'v$n',
        });
        return http.Response(documento!, 200);
      });
      Future<Sesion> abrir() async {
        final db = Firestore(cliente, 'demo', 'prueba');
        await db.ingresar('alumno@example.com', 'prueba');
        return Sesion.abrir(db);
      }

      final s = await abrir();
      s.cursos.elegir('MAT-202');
      s.cursos.marcar('A001', true);
      expect(n, 0);
      s.cursos.confirmar();
      s.alumnos.guardar('A001', 'José');
      await Future<void>.delayed(Duration.zero);
      expect(n, 2);
      final otra = await abrir();
      expect(otra.alumnos.datos['A001'], 'José');
      expect(otra.cursos.inscritos('MAT-202'), {'A001'});
      otra.alumnos.eliminar('A001');
      await Future<void>.delayed(Duration.zero);
      final ultima = await abrir();
      expect(ultima.cursos.total, 0);
      expect(ultima.alumnos.datos.containsKey('A001'), false);
    },
  );
  test(
    'Una escritura rechazada conserva los cambios y permite reintentar',
    () async {
      final s = await Sesion.abrir(Fallo());
      s.materias.guardar('BIO', 'Biología');
      await Future<void>.delayed(Duration.zero);
      expect(s.estado, contains('Pendiente'));
      expect(s.revision, 0);
      await s.guardar();
      expect(s.revision, 1);
      expect(s.estado, 'Sincronizado');
    },
  );
}

class Fallo implements Almacen {
  bool primero = true;
  @override
  Future<Map<String, dynamic>?> leer() async => null;
  @override
  Future<void> escribir(Map<String, dynamic> datos, int revision) async {
    if (primero) {
      primero = false;
      throw StateError('Sin conexión');
    }
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:edumanager/main.dart';
import 'package:edumanager/estado.dart';

void main() {
  test('Evita duplicados y elimina vínculos huérfanos', () {
    final a = Alumnos(), m = Materias(), c = Cursos();
    c.asignar('MAT-202', ['A001', 'A001', 'A002']);
    expect(c.inscritos('MAT-202').length, 2);
    a.eliminar('A001');
    c.sincronizar(a, m);
    expect(c.inscritos('MAT-202'), {'A002'});
    m.eliminar('MAT-202');
    c.sincronizar(a, m);
    expect(c.inscritos('MAT-202'), isEmpty);
  });
  testWidgets('Conserva el curso al cambiar de pestaña', (t) async {
    await t.pumpWidget(const EduManager());
    Future<void> tocar(String s) async {
      await t.tap(
        s.startsWith("Selecciona")
            ? find.byType(DropdownButton<String>)
            : find.text(s).last,
      );
      await t.pumpAndSettle();
    }

    await tocar('Cursos');
    await tocar('Selecciona una materia');
    await tocar('Matemáticas II');
    await tocar('Juan Pérez');
    await tocar('Guardar curso');
    await tocar('Alumnos');
    await tocar('Cursos');
    await tocar('Selecciona una materia');
    await tocar('Matemáticas II');
    expect(find.text('Alumnos seleccionados: 1'), findsOneWidget);
  });
}

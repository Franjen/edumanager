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
    expect(find.text('Alumnos seleccionados: 1'), findsOneWidget);
  });
  testWidgets('CRUD sincronizado entre lista, resumen y curso activo', (
    t,
  ) async {
    await t.pumpWidget(const EduManager());
    Future<void> tocar(Finder f) async {
      await t.tap(f);
      await t.pumpAndSettle();
    }

    Future<void> texto(String s) => tocar(find.text(s).last);
    await texto('Agregar alumno');
    await t.enterText(find.byType(TextFormField).first, 'a004');
    await t.enterText(find.byType(TextFormField).last, 'Ana');
    await texto('Guardar');
    expect(find.textContaining('Alumnos: 4'), findsOneWidget);
    await texto('Cursos');
    await tocar(find.byType(DropdownButton<String>));
    await texto('Matemáticas II');
    await texto('Ana');
    await texto('Guardar curso');
    expect(find.textContaining('Inscripciones: 1'), findsOneWidget);
    await texto('Alumnos');
    await texto('Ana');
    await t.enterText(find.byType(TextFormField).last, 'Ana Ruiz');
    await texto('Guardar');
    await texto('Cursos');
    expect(find.text('Ana Ruiz'), findsOneWidget);
    await texto('Alumnos');
    await tocar(find.byTooltip('Eliminar').last);
    await texto('Eliminar');
    expect(
      find.text('Alumnos: 3 · Materias: 2 · Inscripciones: 0'),
      findsOneWidget,
    );
    await texto('Cursos');
    expect(find.text('Alumnos seleccionados: 0'), findsOneWidget);
    expect(find.text('Ana Ruiz'), findsNothing);
  });
}

# EduManager · Centralización del estado y sincronización visual

APE de Aplicaciones Móviles. El CRUD de alumnos y materias funciona en memoria durante la sesión, sin servidor ni base de datos.

## Cómo comprobarlo

1. En Alumnos, registra a Ana con la matrícula A004. El total pasa de tres a cuatro.
2. En Cursos, elige Matemáticas II, marca a Ana y pulsa Guardar curso. El resumen muestra una inscripción.
3. En Alumnos, toca Ana y cambia su nombre a Ana Ruiz. Vuelve a Cursos. La materia sigue abierta y Ana Ruiz sigue marcada.
4. Elimina a Ana Ruiz desde Alumnos. El total vuelve a tres y las inscripciones a cero. Cursos descarta también la selección temporal.

## Arquitectura

En lib/estado.dart, Alumnos y Materias heredan el CRUD de Catalogo. Cursos mantiene la materia activa, la selección temporal y los grupos confirmados. Cambiar de materia sustituye el borrador por las inscripciones guardadas de la nueva materia.

En lib/main.dart, MultiProvider comparte las instancias y ChangeNotifierProxyProvider2 sincroniza Cursos con los catálogos. Las pantallas observan los datos con watch. Resumen usa select para escuchar solo los totales. Las acciones de curso usan read. IndexedStack conserva las pestañas y setState solo cambia la navegación.

## Ejecución y pruebas

Con Flutter 3.50.3 y Dart 3.14.3, desde la raíz:

```sh
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

Las tres pruebas de test/widget_test.dart comprueban duplicados y eliminación de vínculos, navegación y sincronización visual del CRUD.

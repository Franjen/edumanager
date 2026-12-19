# EduManager · MultiProvider en Flutter

Ejemplo académico para administrar alumnos, materias y cursos en memoria. Los registros se reinician al cerrar la aplicación.

## Ejecución

Con Flutter 3.50.3 y Dart 3.14.3, desde la raíz:

```sh
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

## Arquitectura y verificación

- En lib/main.dart, MultiProvider registra Alumnos y Materias antes de Cursos. Las pantallas observan el estado con watch y guardan el curso con read.
- En lib/estado.dart, ChangeNotifierProxyProvider2 (configurado en main.dart) permite sincronizar Cursos con los catálogos y descartar vínculos eliminados.
- En Alumnos y Materias, toca un registro para editar su nombre. Su identificador se conserva.
- En Cursos, selecciona Matemáticas II, marca a Juan Pérez y guarda. Cambia de pestaña y vuelve a seleccionar la materia. Debe aparecer un alumno seleccionado.
- Elimina a Juan Pérez y vuelve a la materia. El contador debe quedar en cero. Las pruebas de test/widget_test.dart cubren la navegación y la limpieza de inscripciones.

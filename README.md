# EduManager · Integración NoSQL con Firestore, JSON, Futures y Streams

APE de Aplicaciones Móviles. La rama ape-nosql-firestore amplía el CRUD con Provider. Usa las API REST de Firebase Authentication y Firestore mediante http. No requiere FlutterFire CLI.

## Recorrido del CRUD

1. Al crear o editar, Provider actualiza el catálogo. Al eliminar se limpian también las inscripciones. El borrador de un curso se guarda solo al confirmar.
2. Academia.toJson convierte los objetos en mapas y listas. El cliente REST codifica el mapa en el campo datos del documento. Academia.fromJson valida tipos y relaciones al leer.
3. Los Future de lectura y escritura permiten esperar la respuesta sin bloquear la interfaz. Las escrituras se procesan en orden.
4. Un Stream periódico activa una consulta cada 30 segundos en la sesión conectada. asyncMap evita solapar consultas. Solo se aplica una revisión más nueva si no hay cambios pendientes. La suscripción se cancela al liberar la sesión. Cada consulta puede generar lecturas facturables.

Para probarlo, abre dos sesiones con la misma cuenta. Modifica un nombre en la primera y espera la confirmación. En la otra espera el próximo ciclo o pulsa el indicador superior. Prueba también la eliminación. Si hay un borrador, confírmalo o vuelve a seleccionar la materia antes de actualizar. Las versiones incompatibles requieren recargar y conciliar los cambios manualmente.

## Configurar Firebase para la práctica

1. En https://console.firebase.google.com/ crea o selecciona un proyecto de pruebas. Registra una app web y copia projectId y apiKey de su configuración.
2. En Authentication activa Correo electrónico/contraseña y agrega un usuario de prueba. La app inicia sesión con esa cuenta.
3. En Firestore Database crea la base (default) en modo de producción. En Reglas publica firestore.rules en el proyecto de pruebas. Si ya hay reglas, integra solo el bloque de academias y revisa que otras reglas no permitan acceso general.
4. Copia firebase.example.json como firebase.local.json en la raíz y sustituye los dos valores. No incluyas contraseñas ni claves de servicio. El archivo local está excluido de Git.
5. Con Flutter instalado, desde la raíz ejecuta:

```sh
flutter pub get
flutter run -d chrome --dart-define-from-file=firebase.local.json
```

Sin parámetros se abre Demo local, que pierde los cambios al cerrar.

## Verificación en la nube

Inicia sesión, crea A004, inscríbelo en Matemáticas II y guarda el curso. Espera a que aparezca Sincronizado. Comprueba academias/{uid} en la consola. Cierra la app, entra con la misma cuenta y vuelve a elegir la materia. A004 debe seguir marcado. Elimínalo y repite la verificación. Usa datos ficticios.

## Funcionamiento y alcance

- lib/firestore.dart obtiene el token de identidad, lo renueva ante un 401 y usa GET y PATCH autenticados. Cada usuario accede a su documento. El campo datos contiene un texto JSON con alumnos, materias y grupos. El campo revision aumenta con cada escritura.
- lib/sesion.dart carga al iniciar, guarda cambios confirmados en orden y evita escribir selecciones provisionales. Los ejemplos iniciales se envían con el primer cambio. La precondición de versión evita sobrescribir cambios de otra sesión.
- Ante un fallo de red, conserva abierta la aplicación y pulsa Reintentar. Si otra sesión modificó el documento, anota los cambios locales, reinicia para cargar la última versión y vuelve a aplicarlos. No hay fusión automática ni cola persistente sin conexión.
- Diseño para grupos pequeños. Cada escritura reemplaza el conjunto completo. La sincronización entre dispositivos usa consultas periódicas.

## Pruebas locales

```sh
flutter analyze
flutter test
```

Nueve pruebas locales de interfaz, persistencia simulada, mapeo y concurrencia. La comprobación en Firebase real requiere configurar el proyecto y publicar sus reglas.

[Firestore REST](https://firebase.google.com/docs/firestore/use-rest-api) · [Authentication REST](https://firebase.google.com/docs/reference/rest/auth)

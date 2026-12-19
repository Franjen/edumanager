import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'estado.dart';

import 'package:http/http.dart' as http;

import 'firestore.dart';
import 'sesion.dart';

void main() => runApp(const Acceso());

class Acceso extends StatefulWidget {
  const Acceso({super.key});
  @override
  State<Acceso> createState() => _Acceso();
}

class _Acceso extends State<Acceso> {
  final cliente = http.Client();
  final correo = TextEditingController(), password = TextEditingController();
  Sesion? sesion;
  String? error;
  bool ocupado = false;
  Future<void> entrar() async {
    setState(() {
      ocupado = true;
      error = null;
    });
    try {
      final db = Firestore(cliente, proyecto, clave);
      await db.ingresar(correo.text.trim(), password.text);
      password.clear();
      final nueva = await Sesion.abrir(
        db,
        pulsos: Stream<void>.periodic(const Duration(seconds: 30), (_) {}),
      );
      if (!mounted) {
        nueva.dispose();
        return;
      }
      setState(() => sesion = nueva);
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Revisa tus datos, la conexión y los permisos de Firebase.',
        );
      }
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  @override
  void dispose() {
    sesion?.dispose();
    cliente.close();
    correo.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (proyecto.isEmpty && clave.isEmpty) return const EduManager();
    if (sesion != null) return EduManager(sesion: sesion);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(title: const Text('EduManager · Firebase')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                TextField(
                  controller: correo,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                  ),
                ),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Contraseña'),
                ),
                if (error != null) Text(error!),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: ocupado ? null : entrar,
                  child: Text(ocupado ? 'Cargando…' : 'Iniciar sesión'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class EduManager extends StatelessWidget {
  const EduManager({super.key, this.sesion});
  final Sesion? sesion;
  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      if (sesion != null) ...[
        ChangeNotifierProvider.value(value: sesion!),
        ChangeNotifierProvider.value(value: sesion!.alumnos),
        ChangeNotifierProvider.value(value: sesion!.materias),
        ChangeNotifierProvider.value(value: sesion!.cursos),
      ] else ...[
        ChangeNotifierProvider(create: (_) => Alumnos()),
        ChangeNotifierProvider(create: (_) => Materias()),
        ChangeNotifierProxyProvider2<Alumnos, Materias, Cursos>(
          create: (_) => Cursos(),
          update: (_, a, m, c) => c!..sincronizar(a, m),
        ),
      ],
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'EduManager',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xff1a237e),
          foregroundColor: Colors.white,
        ),
      ),
      home: const Inicio(),
    ),
  );
}

class Inicio extends StatefulWidget {
  const Inicio({super.key});
  @override
  State<Inicio> createState() => _Inicio();
}

class _Inicio extends State<Inicio> {
  int pagina = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('EduManager'),
      actions: const [Indicador()],
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Resumen(),
                Expanded(
                  child: IndexedStack(
                    index: pagina,
                    children: const [
                      Lista<Alumnos>('Matrícula'),
                      Lista<Materias>('Código'),
                      Asignacion(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: pagina,
      onDestinationSelected: (i) => setState(() => pagina = i),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.people), label: 'Alumnos'),
        NavigationDestination(icon: Icon(Icons.menu_book), label: 'Materias'),
        NavigationDestination(icon: Icon(Icons.school), label: 'Cursos'),
      ],
    ),
  );
}

class Lista<T extends Catalogo> extends StatelessWidget {
  const Lista(this.etiqueta, {super.key});
  final String etiqueta;
  Future<void> editar(BuildContext context, T modelo, [String? clave]) async {
    var id = clave ?? '', nombre = modelo.datos[clave] ?? '';
    final form = GlobalKey<FormState>();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(clave == null ? 'Nuevo registro' : 'Editar registro'),
        content: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: id,
                  enabled: clave == null,
                  decoration: InputDecoration(labelText: etiqueta),
                  onChanged: (v) => id = v.trim().toUpperCase(),
                  validator: (_) => clave == null ? modelo.validarId(id) : null,
                ),
                TextFormField(
                  initialValue: nombre,
                  decoration: const InputDecoration(labelText: 'Nombre'),
                  onChanged: (v) => nombre = v.trim(),
                  validator: (_) => nombre.isEmpty ? 'Campo obligatorio' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                modelo.guardar(id, nombre);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final modelo = context.watch<T>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => editar(context, modelo),
          icon: const Icon(Icons.add),
          label: Text(T == Alumnos ? 'Agregar alumno' : 'Agregar materia'),
        ),
        Expanded(
          child: ListView(
            children: [
              for (final e in modelo.datos.entries)
                Card(
                  child: ListTile(
                    title: Text(e.value),
                    subtitle: Text(e.key),
                    onTap: () => editar(context, modelo, e.key),
                    trailing: IconButton(
                      tooltip: 'Eliminar',
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text('¿Eliminar ${e.value}?'),
                            content: const Text(
                              'Se quitarán sus inscripciones.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Cancelar'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Eliminar'),
                              ),
                            ],
                          ),
                        );
                        if (ok == true) modelo.eliminar(e.key);
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class Resumen extends StatelessWidget {
  const Resumen({super.key});
  @override
  Widget build(BuildContext context) {
    final a = context.select<Alumnos, int>((p) => p.datos.length);
    final m = context.select<Materias, int>((p) => p.datos.length);
    final c = context.select<Cursos, int>((p) => p.total);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        'Alumnos: $a · Materias: $m · Inscripciones: $c',
        textAlign: TextAlign.center,
      ),
    );
  }
}

class Asignacion extends StatelessWidget {
  const Asignacion({super.key});
  @override
  Widget build(BuildContext context) {
    final materias = context.watch<Materias>().datos;
    final alumnos = context.watch<Alumnos>().datos;
    final cursos = context.watch<Cursos>();
    final materia = cursos.materia;
    final seleccion = cursos.seleccion;
    if (materias.isEmpty) {
      return const Center(child: Text('Agrega una materia para comenzar.'));
    }
    return ListView(
      children: [
        DropdownButton<String>(
          isExpanded: true,
          hint: const Text('Selecciona una materia'),
          value: materia,
          items: [
            for (final e in materias.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) {
            if (v != null) context.read<Cursos>().elegir(v);
          },
        ),
        if (materia != null) ...[
          Text(
            'Alumnos seleccionados: ${seleccion.length}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final e in alumnos.entries)
            CheckboxListTile(
              title: Text(e.value),
              value: seleccion.contains(e.key),
              onChanged: (v) => context.read<Cursos>().marcar(e.key, v == true),
            ),
          FilledButton(
            onPressed: () {
              context.read<Cursos>().confirmar();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Selección confirmada')),
              );
            },
            child: const Text('Guardar curso'),
          ),
        ],
      ],
    );
  }
}

class Indicador extends StatelessWidget {
  const Indicador({super.key});
  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<Sesion?>();
    if (sesion == null) {
      return const Padding(
        padding: EdgeInsets.all(10),
        child: Text('Demo local'),
      );
    }
    return TextButton(
      style: TextButton.styleFrom(foregroundColor: Colors.white),
      onPressed: sesion.estado.startsWith("Pendiente")
          ? sesion.guardar
          : sesion.actualizar,
      child: Text(sesion.estado),
    );
  }
}

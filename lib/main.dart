import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'estado.dart';

void main() => runApp(const EduManager());

class EduManager extends StatelessWidget {
  const EduManager({super.key});
  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => Alumnos()),
      ChangeNotifierProvider(create: (_) => Materias()),
      ChangeNotifierProxyProvider2<Alumnos, Materias, Cursos>(
        create: (_) => Cursos(),
        update: (_, a, m, c) => c!..sincronizar(a, m),
      ),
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
    appBar: AppBar(title: const Text('EduManager')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: [
              const Lista<Alumnos>('Matrícula'),
              const Lista<Materias>('Código'),
              const Asignacion(),
            ][pagina],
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
                  validator: (_) => id.isEmpty
                      ? 'Campo obligatorio'
                      : clave == null && modelo.datos.containsKey(id)
                      ? 'Ya existe'
                      : null,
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

class Asignacion extends StatefulWidget {
  const Asignacion({super.key});
  @override
  State<Asignacion> createState() => _Asignacion();
}

class _Asignacion extends State<Asignacion> {
  String? materia;
  Set<String> seleccion = {};
  @override
  Widget build(BuildContext context) {
    final materias = context.watch<Materias>().datos;
    final alumnos = context.watch<Alumnos>().datos;
    final cursos = context.watch<Cursos>();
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
          onChanged: (v) => setState(() {
            materia = v;
            seleccion = cursos.inscritos(v!).toSet();
          }),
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
              onChanged: (v) => setState(() {
                if (v == true) {
                  seleccion.add(e.key);
                } else {
                  seleccion.remove(e.key);
                }
              }),
            ),
          FilledButton(
            onPressed: () {
              context.read<Cursos>().asignar(materia!, seleccion);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Inscripciones guardadas')),
              );
            },
            child: const Text('Guardar curso'),
          ),
        ],
      ],
    );
  }
}

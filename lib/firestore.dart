import 'dart:convert';

import 'package:http/http.dart' as http;

import 'sesion.dart';

const proyecto = String.fromEnvironment('FIREBASE_PROJECT_ID');
const clave = String.fromEnvironment('FIREBASE_API_KEY');

/// Firebase Authentication y Cloud Firestore mediante sus API REST.
class Firestore implements Almacen, Versionado {
  final http.Client cliente;
  final String proyectoId, apiKey;
  Firestore(this.cliente, this.proyectoId, this.apiKey);
  late String _token, _uid, _refresh;
  String? _version;
  Future<void> ingresar(String correo, String password) async {
    final r = await cliente
        .post(
          Uri.https(
            'identitytoolkit.googleapis.com',
            '/v1/accounts:signInWithPassword',
            {'key': apiKey},
          ),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'email': correo,
            'password': password,
            'returnSecureToken': true,
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw StateError('Acceso rechazado');
    final d = jsonDecode(r.body);
    _token = d['idToken'];
    _uid = d['localId'];
    _refresh = d['refreshToken'];
  }

  Future<http.Response> _enviar([String? cuerpo, bool renovar = true]) async {
    final uri = Uri.https(
      'firestore.googleapis.com',
      '/v1/projects/$proyectoId/databases/(default)/documents/academias/$_uid',
      cuerpo == null
          ? null
          : _version == null
          ? {'currentDocument.exists': 'false'}
          : {'currentDocument.updateTime': _version!},
    );
    final headers = {
      'Authorization': 'Bearer $_token',
      'Content-Type': 'application/json',
    };
    final r =
        await (cuerpo == null
                ? cliente.get(uri, headers: headers)
                : cliente.patch(uri, headers: headers, body: cuerpo))
            .timeout(const Duration(seconds: 20));
    if (r.statusCode == 401 && renovar) {
      final result = await cliente
          .post(
            Uri.https('securetoken.googleapis.com', '/v1/token', {
              'key': apiKey,
            }),
            body: {'grant_type': 'refresh_token', 'refresh_token': _refresh},
          )
          .timeout(const Duration(seconds: 20));
      if (result.statusCode != 200) throw StateError('Sesión vencida');
      final d = jsonDecode(result.body);
      _token = d['id_token'];
      _refresh = d['refresh_token'];
      return _enviar(cuerpo, false);
    }
    return r;
  }

  @override
  Future<Map<String, dynamic>?> leer() async {
    final r = await _enviar();
    if (r.statusCode == 404) return null;
    if (r.statusCode != 200) throw StateError('Error de lectura');
    final doc = jsonDecode(utf8.decode(r.bodyBytes));
    final marca = doc['updateTime'] as String;
    final f = doc['fields'];
    return {
      '_marca': marca,
      ...jsonDecode(f['datos']['stringValue']) as Map<String, dynamic>,
      'revision': int.parse(f['revision']['integerValue']),
    };
  }

  @override
  void aceptar(Map<String, dynamic> d) {
    _version = d["_marca"] as String;
  }

  @override
  Future<void> escribir(Map<String, dynamic> datos, int revision) async {
    final r = await _enviar(
      jsonEncode({
        'fields': {
          'datos': {'stringValue': jsonEncode(datos)},
          'revision': {'integerValue': '${revision + 1}'},
        },
      }),
    );
    if (r.statusCode != 200) throw StateError('Escritura no confirmada');
    _version = jsonDecode(r.body)['updateTime'];
  }
}

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'app/privacidade.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/api_http.dart';
import 'app/app.dart';
import 'app/autenticador_firebase.dart';
import 'app/compartilhador.dart';
import 'app/config.dart';
import 'app/dependencias.dart';
import 'app/notificador.dart';
import 'app/preferencias.dart';
import 'app/seletor_de_foto.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final base = Config.ambiente();
  await Firebase.initializeApp(
    options: Config.local ? null : DefaultFirebaseOptions.currentPlatform,
  );
  final projeto = Config.local ? 'demo-connactions' : 'connactions-app-prod';
  if (Firebase.app().options.projectId != projeto) {
    throw StateError('Firebase incompatível com o ambiente selecionado.');
  }
  if (Config.local) {
    await FirebaseAuth.instance.useAuthEmulator(
      base.host,
      9099,
      automaticHostMapping: false,
    );
  }

  final autenticador = AutenticadorFirebase();
  final preferencias = await PreferenciasDoAparelho.abrir();
  runApp(
    ProviderScope(
      overrides: [
        autenticadorProvider.overrideWithValue(autenticador),
        apiProvider.overrideWithValue(
          ApiHttp(base: base, obterToken: autenticador.obterIdToken),
        ),
        preferenciasProvider.overrideWithValue(preferencias),
        compartilhadorProvider.overrideWithValue(
          const CompartilhadorDoSistema(),
        ),
        seletorDeFotoProvider.overrideWithValue(SeletorDeFotoDoAparelho()),
        notificadorProvider.overrideWithValue(
          Config.local ? NotificadorLocal() : NotificadorFirebase(),
        ),
      ],
      child: const PortaDeTermos(child: AppConnactions()),
    ),
  );
}

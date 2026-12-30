// Valores gerados por flutterfire configure (projeto connactions-app-prod). Para atualizar, rode o comando de novo; não edite à mão.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Opções do Firebase por plataforma. Só o Android está configurado nesta fatia.
abstract final class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions não tem configuração para a web.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions não tem configuração para esta plataforma.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBCPmlJdzEpEo-3e5ittCwyS1HL-kWAU1o',
    appId: '1:269619806610:android:72f49c11df29c00fe3014b',
    messagingSenderId: '269619806610',
    projectId: 'connactions-app-prod',
    storageBucket: 'connactions-app-prod.firebasestorage.app',
  );
}

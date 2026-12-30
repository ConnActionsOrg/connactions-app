import 'package:flutter/services.dart' show appFlavor;

abstract final class Config {
  static Uri endereco({required bool release, String valor = apiUrl}) {
    final uri = Uri.parse(valor);
    if (!uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.path != '/v1' ||
        (uri.scheme != 'https' && (release || uri.scheme != 'http')) ||
        (release &&
            ['localhost', '127.0.0.1', '10.0.2.2', '::1'].contains(uri.host))) {
      throw StateError(
        'Informe API_URL com o endereço da API terminado em /v1. Release exige HTTPS.',
      );
    }
    return uri;
  }

  static const online = 'https://connactions-api.onrender.com/v1';
  static const local = appFlavor == 'local';
  static Uri ambiente({bool local = Config.local, String valor = apiUrl}) {
    final uri = endereco(release: !local, valor: valor);
    if (local
        ? ![
            'http://127.0.0.1:8090/v1',
            'http://10.0.2.2:8090/v1',
          ].contains(valor)
        : valor != online) {
      throw StateError('API_URL incompatível com o ambiente.');
    }
    return uri;
  }

  static const apiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: local ? 'http://127.0.0.1:8090/v1' : online,
  );
}

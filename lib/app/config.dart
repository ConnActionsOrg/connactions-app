/// O piloto usa o Render por padrão. Para desenvolvimento local, defina
/// `--dart-define=API_URL` ao iniciar o Flutter.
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

  static const apiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://connactions-api.onrender.com/v1',
  );
}

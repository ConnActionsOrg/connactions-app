import 'package:connactions_app/app/config.dart';
import 'package:connactions_app/design/widgets/foto_da_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Run usa a API de homologação por padrão', () {
    expect(Config.local, false);
    expect(Config.ambiente().toString(), Config.online);
  });
  test('ambientes não compartilham a API', () {
    const local = 'http://127.0.0.1:8090/v1';
    expect(Config.ambiente(local: true, valor: local).host, '127.0.0.1');
    expect(Config.ambiente(local: false, valor: Config.online).scheme, 'https');
    expect(
      () => Config.ambiente(local: true, valor: Config.online),
      throwsStateError,
    );
    expect(() => Config.ambiente(local: false, valor: local), throwsStateError);
  });
  const base = 'https://api.example.org/v1';
  test('release exige HTTPS e caminho da API', () {
    expect(Config.endereco(release: true, valor: base).host, 'api.example.org');
    for (final url in [
      'http://api.example.org/v1',
      'https://localhost/v1',
      'https://api.example.org',
      'https://foo@api.example.org/v1',
    ]) {
      expect(
        () => Config.endereco(release: true, valor: url),
        throwsStateError,
      );
    }
  });
  test('somente a mídia da API recebe credenciais', () {
    expect(fotoInterna('https://api.example.org/midia/a.jpg', base), isTrue);
    for (final url in [
      'https://api.example.org.evil.test/midia/a.jpg',
      'http://api.example.org/midia/a.jpg',
      'https://api.example.org:5000/midia/a.jpg',
      'https://api.example.org/v1/eu',
    ]) {
      expect(fotoInterna(url, base), isFalse);
    }
  });
}

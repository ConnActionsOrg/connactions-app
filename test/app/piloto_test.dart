import 'package:connactions_app/app/config.dart';
import 'package:connactions_app/design/widgets/foto_da_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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

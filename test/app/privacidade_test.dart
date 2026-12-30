import 'package:connactions_app/api/api_http.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';

void main() {
  ApiHttp cliente(Response Function(Request) responder) => ApiHttp(
    base: Uri.parse('https://example.org/v1'),
    obterToken: () async => 'token',
    cliente: MockClient((r) async => responder(r)),
  );
  test(
    'consultar não cria perfil, aceitar envia a versão e registra o aceite',
    () async {
      final chamadas = <String>[];
      final api = cliente((r) {
        chamadas.add('${r.method} ${r.url.path}');
        expect(r.headers['Authorization'], 'Bearer token');
        if (r.method == 'GET') {
          if (r.url.path.endsWith('/termos')) {
            return Response(
              '{"perfil":false,"aceito":false,"versao":"1"}',
              200,
            );
          }
          return Response(
            '{"erro":{"codigo":"perfil_nao_criado","mensagem":"pendente"}}',
            403,
          );
        }
        expect(r.headers['X-Termos'], '1');
        return Response('', 204);
      });
      expect(await api.consultarCadastro(), (perfil: false, aceito: false));
      expect(chamadas, ['GET /v1/eu/termos']);
      await api.cadastrar(nome: 'Marina', handle: 'mari');
      expect(chamadas, ['GET /v1/eu/termos', 'POST /v1/eu/cadastro']);
    },
  );
  test('exclusão confirma o perfil e exige resposta 202', () async {
    final api = cliente((r) {
      expect(r.method, 'DELETE');
      expect(r.url.path, '/v1/eu');
      expect(r.headers['X-Confirmar-Exclusao'], 'meu-id');
      return Response('', 202);
    });
    await api.excluirConta('meu-id');
    await expectLater(
      cliente((_) => Response('', 200)).excluirConta('meu-id'),
      throwsStateError,
    );
  });
}

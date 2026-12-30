import 'dart:async';
import 'dart:convert';
import 'package:connactions_app/api/api_http.dart';
import 'package:connactions_app/app/dependencias.dart';
import 'package:connactions_app/app/privacidade.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import '../apoio/autenticador_falso.dart';

Widget porta(Future<Response> Function(Request) responder) => ProviderScope(
  overrides: [
    autenticadorProvider.overrideWithValue(
      AutenticadorFalso(conta: contaDeTeste),
    ),
    apiProvider.overrideWithValue(
      ApiHttp(
        base: Uri.parse('https://example.org/v1'),
        obterToken: () async => 'token',
        cliente: MockClient(responder),
      ),
    ),
  ],
  child: const PortaDeTermos(child: MaterialApp(home: Text('Turmas'))),
);

Future<void> tocar(WidgetTester t, String texto) async {
  if (find.text(texto).evaluate().isEmpty) {
    await t.scrollUntilVisible(
      find.text(texto),
      250,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await t.ensureVisible(find.text(texto));
  await t.pumpAndSettle();
  await t.tap(find.text(texto));
  await t.pumpAndSettle();
}

Response estado(bool perfil, bool aceito) => Response(
  jsonEncode({'perfil': perfil, 'aceito': aceito, 'versao': '1'}),
  200,
);
void main() {
  testWidgets('Quem já aceitou não vê os termos durante a consulta', (t) async {
    final resposta = Completer<Response>();
    await t.pumpWidget(porta((_) => resposta.future));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text(termos), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    resposta.complete(estado(true, true));
    await t.pumpAndSettle();
    expect(find.text('Turmas'), findsOneWidget);
  });
  testWidgets('Nome sugerido, @ obrigatório, conflito e aceite no final', (
    t,
  ) async {
    var gravacoes = 0;
    await t.pumpWidget(
      porta((r) async {
        if (r.method == 'GET') return estado(false, false);
        expect(r.url.path, '/v1/eu/cadastro');
        expect(r.headers['X-Termos'], '1');
        final dados = jsonDecode(r.body);
        expect(dados['nome'], 'Marina Duarte');
        if (++gravacoes == 1) {
          expect(dados['handle'], 'mari');
          return Response(
            '{"erro":{"codigo":"handle_em_uso","mensagem":"Ocupado"}}',
            422,
          );
        }
        expect(dados['handle'], 'mari.2');
        return Response('', 204);
      }),
    );
    await t.pumpAndSettle();
    expect(find.text('Marina Duarte'), findsOneWidget);
    await tocar(t, 'Continuar');
    expect(find.text(termos), findsNothing);
    await t.enterText(find.byType(TextFormField).last, '@Mari');
    await tocar(t, 'Continuar');
    expect(gravacoes, 0);
    expect(find.text(termos), findsOneWidget);
    await tocar(t, 'Aceitar termos e criar conta');
    expect(find.text('Ocupado'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).last, 'mari.2');
    await tocar(t, 'Continuar');
    await tocar(t, 'Aceitar termos e criar conta');
    expect(find.text('Turmas'), findsOneWidget);
  });
  testWidgets(
    'Erro de rede não inicia cadastro e perfil antigo só aceita os termos',
    (t) async {
      var consultas = 0;
      await t.pumpWidget(
        porta((r) async {
          if (consultas++ == 0) throw ClientException('offline');
          if (r.method == 'GET') return estado(true, false);
          expect(r.method, 'PUT');
          expect(r.url.path, '/v1/eu/termos');
          return Response('', 204);
        }),
      );
      await t.pumpAndSettle();
      expect(find.text(termos), findsNothing);
      await tocar(t, 'Tentar novamente');
      expect(find.byType(TextFormField), findsNothing);
      await tocar(t, 'Li e aceito os termos');
      expect(find.text('Turmas'), findsOneWidget);
    },
  );
}

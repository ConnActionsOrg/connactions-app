import 'dart:async';

import 'package:connactions_app/api/erro_da_api.dart';
import 'package:connactions_app/design/widgets/pilha_de_avatares.dart';
import 'package:connactions_app/features/feed/tela_do_feed.dart';
import 'package:connactions_app/features/turmas/seletor_de_turma.dart';
import 'package:connactions_app/features/turmas/tela_da_turma.dart';
import 'package:connactions_app/features/turmas/tela_de_entrar_na_turma.dart';
import 'package:connactions_app/features/turmas/tela_de_nova_turma.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../apoio/app_de_teste.dart';
import '../../apoio/visibilidade.dart';
import '../../apoio/compartilhador_falso.dart';
import '../../apoio/fake_api.dart';
import '../../apoio/preferencias_em_memoria.dart';

final eu = pessoaDoEu(euDeTeste());
final bia = pessoaDeTeste();

Future<void> abrirFeed(
  WidgetTester tester, {
  FakeApi? api,
  PreferenciasEmMemoria? preferencias,
  CompartilhadorFalso? compartilhador,
}) async {
  await tester.pumpWidget(
    appDeTeste(
      api: api,
      preferencias: preferencias,
      compartilhador: compartilhador,
    ),
  );
  await tester.pumpAndSettle();
  final alvo = find.text(
    preferencias?.valores['turma_ativa_id'] == 'turma-2'
        ? 'Cozinha & Prosa'
        : 'Turma do Domingo',
  );
  if (alvo.evaluate().isNotEmpty) {
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }
  expect(find.byType(TelaDoFeed), findsOneWidget);
}

Finder naPilula(String texto) => find.text(texto);

void main() {
  testWidgets('sem turmas: o vazio com as duas ações', (tester) async {
    await abrirFeed(tester, api: FakeApi(eu: euDeTeste()));

    expect(find.text('Nenhuma turma por aqui ainda'), findsOneWidget);
    expect(
      find.text(
        'Crie uma turma para os seus amigos ou entre numa com o código de convite.',
      ),
      findsOneWidget,
    );
    expect(find.byType(SeletorDeTurma), findsNothing);

    await tocar(tester, find.text('Criar turma'));
    await tester.pumpAndSettle();
    expect(find.byType(TelaDeNovaTurma), findsOneWidget);
  });

  testWidgets('"Entrar com código" abre a tela de entrar', (tester) async {
    await abrirFeed(tester, api: FakeApi(eu: euDeTeste()));
    await tocar(tester, find.text('Entrar com código'));
    await tester.pumpAndSettle();
    expect(find.byType(TelaDeEntrarNaTurma), findsOneWidget);
  });

  testWidgets('com turma: pílula, de quem é a vez e os membros', (
    tester,
  ) async {
    await abrirFeed(
      tester,
      api: FakeApi(
        eu: euDeTeste(),
        turmas: [turmaDeTeste(vezDe: bia, totalDeMembros: 2)],
        membrosPor: {
          'turma-1': [membroDeTeste(eu, 1), membroDeTeste(bia, 2)],
        },
      ),
    );

    expect(naPilula('Turma do Domingo'), findsOneWidget);
    expect(
      find.text('Ver participantes').evaluate().isNotEmpty ||
          find.text('Gerenciar turma').evaluate().isNotEmpty,
      isTrue,
    );
    expect(find.text('É a vez de Bia propor'), findsOneWidget);
    expect(
      find.text('Quando Bia lançar, a atividade aparece aqui.'),
      findsOneWidget,
    );
    expect(find.textContaining('2 membros · juntos desde'), findsOneWidget);
    expect(find.byType(PilhaDeAvatares), findsOneWidget);
    expect(find.text('Nenhuma turma por aqui ainda'), findsNothing);
  });

  testWidgets('quando a vez é minha, o cartão fala comigo', (tester) async {
    await abrirFeed(
      tester,
      api: FakeApi(eu: euDeTeste(), turmas: [turmaDeTeste()]),
    );
    expect(find.text('É a sua vez de propor!'), findsOneWidget);
    expect(find.text('Lance a próxima atividade da turma.'), findsOneWidget);
    expect(find.text('Propor atividade'), findsOneWidget);
  });

  testWidgets('erro ao listar mostra tentar de novo e recupera', (
    tester,
  ) async {
    final api = FakeApi(
      eu: euDeTeste(),
      turmas: [turmaDeTeste()],
      falhaAoListarTurmas: const ErroDeRede('caiu'),
    );
    await abrirFeed(tester, api: api);
    expect(
      find.text('Sem conexão com a API. Confira a rede e tente de novo.'),
      findsOneWidget,
    );

    api.falhaAoListarTurmas = null;
    await tocar(tester, find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(naPilula('Turma do Domingo'), findsOneWidget);
  });

  testWidgets('erro no perfil também recupera com tentar de novo', (
    tester,
  ) async {
    final api = FakeApi(
      eu: euDeTeste(),
      turmas: [turmaDeTeste()],
      falhaAoObter: const ErroDeRede('caiu'),
    );
    await abrirFeed(tester, api: api);
    expect(
      find.text('Sem conexão com a API. Confira a rede e tente de novo.'),
      findsOneWidget,
    );

    api.falhaAoObter = null;
    await tocar(tester, find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(naPilula('Turma do Domingo'), findsOneWidget);
  });

  testWidgets('carregando mostra o indicador', (tester) async {
    final api = FakeApi(eu: euDeTeste(), turmas: [turmaDeTeste()])
      ..segurarListarTurmas = Completer<void>();
    await tester.pumpWidget(appDeTeste(api: api));
    // sem pumpAndSettle: a lista está presa e o indicador gira para sempre
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    api.segurarListarTurmas!.complete();
    await tester.pumpAndSettle();
    expect(naPilula('Turma do Domingo'), findsOneWidget);
  });

  testWidgets('"Convidar amigos" compartilha o convite com o código', (
    tester,
  ) async {
    final compartilhador = CompartilhadorFalso();
    await abrirFeed(
      tester,
      api: FakeApi(eu: euDeTeste(), turmas: [turmaDeTeste()]),
      compartilhador: compartilhador,
    );

    // o botão está na faixa que a barra de abas cobre: `ensureVisible` rola até ele de verdade
    // (`scrollUntilVisible` pararia logo, porque o botão já está construído na folga da lista)
    await ver(tester, find.text('Convidar amigos'));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Convidar amigos'));
    await tester.pumpAndSettle();

    expect(compartilhador.textos.single, contains('ABCD2345'));
  });

  testWidgets('tocar no cartão dos membros abre a turma', (tester) async {
    await abrirFeed(
      tester,
      api: FakeApi(eu: euDeTeste(), turmas: [turmaDeTeste()]),
    );
    await tocar(tester, find.text('1 membro'));
    await tester.pumpAndSettle();
    expect(find.byType(TelaDaTurma), findsOneWidget);
  });

  testWidgets('abre com a turma salva nas preferências', (tester) async {
    await abrirFeed(
      tester,
      api: FakeApi(
        eu: euDeTeste(),
        turmas: [
          turmaDeTeste(id: 'turma-1'),
          turmaDeTeste(id: 'turma-2', nome: 'Cozinha & Prosa', emoji: '☕'),
        ],
      ),
      preferencias: PreferenciasEmMemoria({'turma_ativa_id': 'turma-2'}),
    );
    expect(naPilula('Cozinha & Prosa'), findsOneWidget);
    expect(naPilula('Turma do Domingo'), findsNothing);
  });

  testWidgets('id salvo de turma que não existe cai na primeira', (
    tester,
  ) async {
    await abrirFeed(
      tester,
      api: FakeApi(eu: euDeTeste(), turmas: [turmaDeTeste()]),
      preferencias: PreferenciasEmMemoria({'turma_ativa_id': 'turma-99'}),
    );
    expect(naPilula('Turma do Domingo'), findsOneWidget);
  });

  testWidgets('o fundo da tela é a superfície da identidade pastel', (
    tester,
  ) async {
    await abrirFeed(
      tester,
      api: FakeApi(eu: euDeTeste(), turmas: [turmaDeTeste()]),
    );
    final scaffold = find.descendant(
      of: find.byType(TelaDoFeed),
      matching: find.byType(Scaffold),
    );
    final cor =
        tester.widget<Scaffold>(scaffold).backgroundColor ??
        Theme.of(tester.element(scaffold)).scaffoldBackgroundColor;
    expect(cor, const Color(0xFFFFFFFF));
  });
}

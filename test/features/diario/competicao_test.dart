import 'package:connactions_app/design/tema.dart';
import 'package:connactions_app/app/dependencias.dart';
import 'package:connactions_app/features/diario/competicao.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../apoio/fake_api.dart';

void main() {
  final dados = Placar({
    'agora': '2026-11-01T04:00:00Z',
    'mes': '2026-11',
    'extrato': [
      for (final nome in ['Ana', 'Bia', 'Caio', 'Dani'])
        {
          'pessoa': nome,
          'nome': nome,
          'handle': nome.toLowerCase(),
          'titulo': 'Pizza',
          'mes': '2026-11',
          'participacao': 10,
          'proposta': 0,
          'voto': 2,
          'premio': nome == 'Dani' ? 0 : 15,
        },
      {
        'pessoa': 'Dani',
        'nome': 'Dani',
        'handle': 'dani',
        'titulo': 'Praia',
        'mes': '2026-10',
        'participacao': 10,
        'proposta': 5,
        'voto': 2,
        'premio': 8,
      },
    ],
    'rodadas': [],
  });
  test('meses, empates e geral', () {
    expect(dados.meses, ['2026-11', '2026-10']);
    expect(dados.classificar('2026-11').map((e) => e.lugar), [1, 1, 1, 4]);
    expect(dados.classificar('2026-10').single.pontos, 25);
    expect(dados.classificar('geral').first.pontos, 37);
  });
  testWidgets('ranking mostra extrato e permite ver os demais integrantes', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: temaClaro(),
          home: Scaffold(
            body: ListView(
              children: [PainelRanking(turma: 'a', dados: AsyncData(dados))],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ver ranking completo'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dani'));
    await tester.tap(find.text('Dani'));
    await tester.pumpAndSettle();
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.textContaining('+10 participação'), findsOneWidget);
  });
  testWidgets(
    'voto secreto mostra o próprio post sem botão e permite escolher outro',
    (tester) async {
      final api = FakeApi();
      final ana = pessoaDeTeste(id: 'ana');
      final a = atividadeDeTeste(
        registros: [
          registroDeTeste(autor: ana),
          registroDeTeste(
            id: 'outra',
            autor: pessoaDeTeste(id: 'bia'),
          ),
        ],
      );
      final r = RodadaCompetitiva({
        'titulo': 'Pizza',
        'aberta': true,
        'fim': '2026-11-02T04:00:00Z',
      }, DateTime.utc(2026, 11, 1, 4));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiProvider.overrideWithValue(api)],
          child: MaterialApp(
            theme: temaClaro(),
            home: Scaffold(
              body: Votacao(atividade: a, rodada: r, eu: 'ana'),
            ),
          ),
        ),
      );
      expect(
        find.bySemanticsLabel(RegExp('Ampliar foto de')),
        findsNWidgets(2),
      );
      expect(find.text('Sua foto'), findsOneWidget);
      await tester.tap(find.text('Votar'));
      await tester.pump();
      expect(api.chamadas, contains('votar:ativ-1:outra'));
      await tester.pumpWidget(const SizedBox());
    },
  );
}

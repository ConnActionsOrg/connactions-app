import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../apoio/app_de_teste.dart';
import '../../apoio/fake_api.dart';
import '../../apoio/visibilidade.dart';

void main() {
  final agora = DateTime.utc(2031, 1, 5, 10);
  testWidgets(
    'Mostra todas as minhas vezes por prazo e separa o desafio ativo',
    (tester) async {
      tester.view.physicalSize = const Size(360, 1700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = FakeApi(
        eu: euDeTeste(),
        turmas: [
          turmaDeTeste(
            nome: 'Noite',
            proporAte: agora.add(const Duration(hours: 14)),
          ),
          turmaDeTeste(
            id: '2',
            nome: 'Almoço',
            proporAte: agora.add(const Duration(hours: 2)),
          ),
          turmaDeTeste(
            id: '3',
            nome: 'Trilha',
            desafio: 'Pôr do sol',
            finalizaEm: agora.add(const Duration(hours: 7)),
          ),
          turmaDeTeste(
            id: '4',
            nome: 'Clube',
            vezDe: pessoaDeTeste(),
            proporAte: agora.add(const Duration(hours: 4)),
          ),
        ],
      );
      await tester.pumpWidget(appDeTeste(api: api, agora: agora));
      await tester.pumpAndSettle();
      expect(find.text('Propor'), findsNWidgets(2));
      expect(
        tester.getTopLeft(find.text('Almoço').first).dy,
        lessThan(tester.getTopLeft(find.text('Noite').first).dy),
      );
      expect(find.text('Pôr do sol'), findsOneWidget);
      expect(find.text('07h 00m 00s'), findsOneWidget);
      expect(find.text('Vez de Bia'), findsOneWidget);
      await tester.tap(find.text('Diários'));
      await tester.pumpAndSettle();
      expect(find.text('0 memórias'), findsNWidgets(4));
      await tester.tap(find.text('Trilha'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Trilha vão aparecer'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
  testWidgets('Membro comenta no desafio aberto sem ter enviado foto', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final api = FakeApi(
      eu: euDeTeste(),
      turmas: [turmaDeTeste(desafio: 'Passeio')],
      abertaPor: {
        'turma-1': atividadeDeTeste(
          titulo: 'Passeio',
          proponente: pessoaDeTeste(),
        ),
      },
    );
    await tester.pumpWidget(appDeTeste(api: api, agora: agora));
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Turma do Domingo'));
    await tester.pumpAndSettle();
    expect(find.text('Gerenciar turma'), findsOneWidget);
    await tocar(tester, find.text('Comentar desafio'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Que horas?');
    await tester.pump();
    await tester.tap(find.byTooltip('Enviar'));
    await tester.pumpAndSettle();
    expect(api.chamadas, contains('comentar:ativ-1:Que horas?'));
    expect(find.text('Que horas?'), findsOneWidget);
  });
}

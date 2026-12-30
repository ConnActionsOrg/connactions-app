import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../apoio/app_de_teste.dart';
import '../../apoio/fake_api.dart';
import '../../apoio/visibilidade.dart';

void main() {
  Future<void> abrir(WidgetTester t, FakeApi api) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(appDeTeste(api: api));
    await t.pumpAndSettle();
    await t.tap(find.text('Perfil'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Enviar feedback'));
    await t.pumpAndSettle();
  }

  testWidgets('Usuário envia erro sem acesso à caixa', (t) async {
    final api = FakeApi(eu: euDeTeste());
    await abrir(t, api);
    expect(find.text('Feedbacks recebidos'), findsNothing);
    await t.tap(find.text('Relatar erro'));
    await t.pumpAndSettle();
    await tocar(t, find.text('Enviar feedback'));
    await t.pumpAndSettle();
    expect(api.relatos, isEmpty);
    await tocar(t, find.byType(DropdownButtonFormField<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('Turmas').last);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), 'Falha ao carregar');
    await tocar(t, find.text('Enviar feedback'));
    await t.pumpAndSettle();
    expect(api.relatos.single.tipo, 'erro');
    expect(api.relatos.single.tela, 'Turmas');
    expect(api.relatos.single.mensagem, 'Falha ao carregar');
  });
  testWidgets('Dev vê a lista privada com autor e tela', (t) async {
    final api = FakeApi(eu: euDeTeste())..dev = true;
    await api.enviarFeedback('sugestao', 'Perfil', 'Mudar a capa');
    await abrir(t, api);
    await t.tap(find.text('Feedbacks recebidos'));
    await t.pumpAndSettle();
    expect(find.text('Sugestão · Perfil'), findsOneWidget);
    expect(find.textContaining('@marina'), findsOneWidget);
    expect(find.text('Mudar a capa'), findsOneWidget);
  });
}

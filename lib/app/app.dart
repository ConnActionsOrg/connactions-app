import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design/tema.dart';
import '../features/notificacoes/cadastro_do_aparelho.dart';
import '../features/notificacoes/ouvinte_de_avisos.dart';
import 'roteador.dart';

class AppConnactions extends ConsumerWidget {
  const AppConnactions({super.key});

  static final _tema = temaClaro();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // sem ouvinte o provider nem nasce: é daqui que o cadastro do aparelho vive o app inteiro
    ref.listen(cadastroDoAparelhoProvider, (_, _) {});
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'ConnActions',
      theme: _tema,
      routerConfig: ref.watch(roteadorProvider),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (_, rotas) =>
          OuvinteDeAvisos(child: rotas ?? const SizedBox.shrink()),
    );
  }
}

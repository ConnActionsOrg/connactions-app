import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_http.dart';
import '../api/erro_da_api.dart';
import '../design/tema.dart';
import 'dependencias.dart';
import 'preferencias.dart';
import 'sessao.dart';

const termos = '''Termos de uso • versão 1

Ao participar, você compartilha atividades com outras pessoas. Atividades novas são públicas por padrão. Nelas, fotos e legendas podem aparecer na Comunidade, inclusive para pessoas de fora da turma. Quem propõe a atividade pode restringi-la à turma antes de publicar. A opção de visibilidade no Perfil controla a exibição no perfil.

Confira o público antes de postar. Quem vê uma foto pode salvar uma cópia. Publique apenas conteúdo que você tem direito de compartilhar, com autorização das pessoas retratadas. Não publique conteúdo ilegal, ofensivo ou íntimo de terceiros.

Usamos Firebase para identificação e notificações, Render para a API e Supabase para dados e fotos. Tratamos dados de login, perfil, turmas, publicações, interações e identificadores de aparelho para operar esses recursos.

Você pode apagar seus registros e excluir sua conta no Perfil. Na exclusão, removemos os dados pessoais da conta e solicitamos a remoção dos arquivos e do login do app. Contribuições de outras pessoas podem permanecer em atividades sem sua identificação. A exclusão não alcança cópias feitas por terceiros.

Dúvidas, denúncias ou pedidos de exclusão
connactions.app@gmail.com''';

class PortaDeTermos extends ConsumerWidget {
  const PortaDeTermos({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conta = ref.watch(contaProvider);
    if (conta.isLoading) return const SizedBox.shrink();
    final uid = conta.value?.uid;
    if (uid == null) return child;
    return _Aceite(
      key: ValueKey(uid),
      api: ref.watch(apiProvider) as ApiHttp,
      sair: ref.read(autenticadorProvider).sair,
      child: child,
    );
  }
}

class _Aceite extends StatefulWidget {
  const _Aceite({
    super.key,
    required this.api,
    required this.sair,
    required this.child,
  });
  final ApiHttp api;
  final Future<void> Function() sair;
  final Widget child;
  @override
  State<_Aceite> createState() => _AceiteState();
}

class _AceiteState extends State<_Aceite> {
  bool? aceito;
  bool ocupado = true;
  String? erro;
  @override
  void initState() {
    super.initState();
    _consultar();
  }

  Future<void> _consultar({bool confirmar = false}) async {
    setState(() {
      ocupado = true;
      erro = null;
    });
    try {
      if (confirmar) await widget.api.aceitarTermos();
      if (mounted) aceito = await widget.api.termosAceitos();
    } catch (e) {
      erro = e is StateError
          ? 'Atualize o aplicativo para continuar.'
          : 'Não foi possível verificar os termos. Confira a conexão e tente de novo.';
    } finally {
      if (mounted) {
        setState(() {
          ocupado = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (aceito == true) return widget.child;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: temaClaro(),
      home: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Builder(
                builder: (c) => Text(
                  'Antes de participar',
                  style: Theme.of(c).textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: 20),
              const Text(termos, style: TextStyle(height: 1.45)),
              const SizedBox(height: 20),
              if (erro != null) Text(erro!),
              if (ocupado)
                const LinearProgressIndicator()
              else ...[
                FilledButton(
                  onPressed: () => _consultar(confirmar: aceito == false),
                  child: Text(
                    aceito == false
                        ? 'Li e aceito os termos'
                        : 'Tentar novamente',
                  ),
                ),
                TextButton(
                  onPressed: widget.sair,
                  child: const Text('Sair sem aceitar'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class PrivacidadePerfil extends ConsumerStatefulWidget {
  const PrivacidadePerfil({super.key, required this.id});
  final String id;
  @override
  ConsumerState<PrivacidadePerfil> createState() => _PrivacidadePerfilState();
}

class _PrivacidadePerfilState extends ConsumerState<PrivacidadePerfil> {
  bool ocupado = false;
  Future<void> _excluir() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Excluir sua conta?'),
        content: const Text(
          'Esta ação é definitiva. Seu perfil, registros, comentários e conexões serão removidos. Fotos, miniaturas e login do app serão apagados em segundo plano. Contribuições de outros participantes podem permanecer sem seu nome. Sua conta Google continuará existindo.\n\nPor segurança, entre novamente se o login tiver mais de cinco minutos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Excluir definitivamente'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    setState(() => ocupado = true);
    final auth = ref.read(autenticadorProvider);
    final prefs = ref.read(preferenciasProvider);
    final notificacoes = ref.read(notificadorProvider);
    final avisos = ScaffoldMessenger.of(context);
    bool excluida = false;
    try {
      await ref.read(apiProvider).excluirConta(widget.id);
      excluida = true;
      PaintingBinding.instance.imageCache
        ..clear()
        ..clearLiveImages();
      for (final chave in ChaveDePreferencia.todas) {
        try {
          await prefs.apagar(chave);
        } catch (_) {}
      }
      try {
        await notificacoes.apagarToken().timeout(const Duration(seconds: 4));
      } catch (_) {}
      if (avisos.mounted) {
        avisos.showSnackBar(
          const SnackBar(
            content: Text('Conta removida. Limpeza de arquivos em andamento.'),
          ),
        );
      }
      await auth.sair();
    } catch (e) {
      if (avisos.mounted) {
        avisos.showSnackBar(
          SnackBar(
            content: Text(
              excluida
                  ? 'Conta removida. Saia do aplicativo.'
                  : e is ErroDaApi
                  ? e.mensagem
                  : 'Não foi possível confirmar a exclusão. Verifique sua conexão.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextButton(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            scrollable: true,
            content: const Text(termos),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Fechar'),
              ),
            ],
          ),
        ),
        child: const Text('Termos de uso e privacidade'),
      ),
      TextButton(
        onPressed: ocupado ? null : _excluir,
        style: TextButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.error,
        ),
        child: Text(ocupado ? 'Excluindo…' : 'Excluir minha conta'),
      ),
    ],
  );
}

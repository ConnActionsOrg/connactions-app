import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_http.dart';
import '../api/erro_da_api.dart';
import '../design/tema.dart';
import '../design/widgets/marca.dart';
import '../design/widgets/avatar.dart';
import 'autenticador.dart';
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
      conta: conta.requireValue!,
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
    required this.conta,
    required this.sair,
    required this.child,
  });
  final ContaLogada conta;
  final ApiHttp api;
  final Future<void> Function() sair;
  final Widget child;
  @override
  State<_Aceite> createState() => _AceiteState();
}

class _AceiteState extends State<_Aceite> {
  final _form = GlobalKey<FormState>();
  final _handle = TextEditingController();
  late final TextEditingController _nome;
  bool? _perfil;
  bool _pronto = false, _termos = false, _ocupado = false;
  String? _erro, _erroHandle;
  @override
  void initState() {
    super.initState();
    final conta = widget.conta;
    final nome = conta.nome?.trim() ?? '';
    _nome = TextEditingController(
      text: nome.isNotEmpty
          ? nome
          : (conta.email ?? '')
                .split('@')
                .first
                .replaceAll(RegExp(r'[._-]+'), ' ')
                .trim(),
    );
    _consultar();
  }

  @override
  void dispose() {
    _nome.dispose();
    _handle.dispose();
    super.dispose();
  }

  String get _usuario =>
      _handle.text.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();
  Future<void> _consultar() async {
    setState(() {
      _perfil = null;
      _erro = null;
      _ocupado = true;
    });
    try {
      final estado = await widget.api.consultarCadastro();
      if (!mounted) return;
      _perfil = estado.perfil;
      _pronto = estado.aceito && estado.perfil;
      _termos = estado.perfil;
    } catch (e) {
      _erro = e is StateError
          ? 'Atualize o aplicativo para continuar.'
          : 'Não foi possível consultar sua conta. Confira a conexão.';
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Future<void> _confirmar() async {
    if (_ocupado) return;
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      if (_perfil == true) {
        await widget.api.aceitarTermos();
      } else {
        await widget.api.cadastrar(nome: _nome.text.trim(), handle: _usuario);
      }
      _pronto = true;
    } on ErroDaApi catch (e) {
      if (!mounted) return;
      if (e.codigo == 'perfil_existente') {
        await _consultar();
        return;
      }
      if (e.handleEmUso) {
        _termos = false;
        _erroHandle = e.mensagem;
      } else {
        _erro = e.mensagem;
      }
    } catch (_) {
      _erro =
          'Não foi possível confirmar. Confira a conexão e tente novamente.';
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  void _avancar() {
    if (!_form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _termos = true;
      _erro = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_pronto) return widget.child;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: temaClaro(),
      home: Scaffold(
        body: SafeArea(child: Builder(builder: _conteudo)),
      ),
    );
  }

  Widget _conteudo(BuildContext context) {
    final tema = Theme.of(context);
    if (_perfil == null && _ocupado) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Marca(tamanho: 64),
            SizedBox(height: 24),
            CircularProgressIndicator(),
          ],
        ),
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListView(
          key: ValueKey(_termos),
          padding: const EdgeInsets.all(24),
          children: [
            Row(
              children: [
                const Marca(tamanho: 38),
                const SizedBox(width: 8),
                Text('ConnActions', style: tema.textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 28),
            if (_perfil == null)
              Text(
                'Vamos tentar de novo?',
                style: tema.textTheme.headlineMedium,
              )
            else if (!_termos) ...[
              Text('Crie sua conta', style: tema.textTheme.headlineLarge),
              const SizedBox(height: 8),
              const Text('Como a sua turma vai encontrar você?'),
              const SizedBox(height: 24),
              Center(
                child: Avatar(
                  nome: widget.conta.nome ?? 'Você',
                  fotoUrl: widget.conta.fotoUrl,
                  tamanho: 80,
                ),
              ),
              if (widget.conta.email != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(widget.conta.email!, textAlign: TextAlign.center),
                ),
              const SizedBox(height: 24),
              Form(
                key: _form,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _nome,
                      decoration: const InputDecoration(labelText: 'Seu nome'),
                      maxLength: 80,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      validator: (v) =>
                          v == null ||
                              v.trim().isEmpty ||
                              v.trim().runes.length > 80
                          ? 'Informe seu nome com até 80 caracteres.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _handle,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: 'Nome de usuário',
                        prefixText: '@',
                        hintText: 'seu.nome',
                        helperText:
                            'De 3 a 20 caracteres. Use letras sem acento, números, ponto ou sublinhado.',
                        helperMaxLines: 3,
                        errorText: _erroHandle,
                        errorMaxLines: 2,
                      ),
                      onChanged: (_) {
                        if (_erroHandle != null) {
                          setState(() => _erroHandle = null);
                        }
                      },
                      validator: (_) =>
                          RegExp(r'^[a-z0-9._]{3,20}$').hasMatch(_usuario)
                          ? null
                          : 'Escolha um @ válido de 3 a 20 caracteres.',
                      onFieldSubmitted: (_) => _avancar(),
                    ),
                  ],
                ),
              ),
            ] else ...[
              if (_perfil == false) ...[
                Text(
                  'Quase lá, ${_nome.text.trim().split(' ').first}!',
                  style: tema.textTheme.headlineMedium,
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _ocupado
                        ? null
                        : () => setState(() {
                            _termos = false;
                            _erro = null;
                          }),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text('Editar @$_usuario'),
                  ),
                ),
              ] else
                Text(
                  'Antes de participar',
                  style: tema.textTheme.headlineMedium,
                ),
              const SizedBox(height: 16),
              const Text(termos, style: TextStyle(height: 1.45)),
            ],
            const SizedBox(height: 22),
            if (_erro != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _erro!,
                  style: TextStyle(color: tema.colorScheme.error),
                ),
              ),
            if (_ocupado)
              const LinearProgressIndicator()
            else ...[
              FilledButton(
                onPressed: _perfil == null
                    ? _consultar
                    : _termos
                    ? _confirmar
                    : _avancar,
                child: Text(
                  _perfil == null
                      ? 'Tentar novamente'
                      : !_termos
                      ? 'Continuar'
                      : _perfil == true
                      ? 'Li e aceito os termos'
                      : 'Aceitar termos e criar conta',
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

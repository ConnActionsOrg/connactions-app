import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../api/mensagens.dart';
import '../../api/modelos/feedback.dart';
import '../../app/dependencias.dart';
import '../../design/cores.dart';
import '../../design/widgets/abertura_de_secao.dart';
import '../../design/widgets/aviso.dart';
import '../../design/widgets/cabecalho.dart';

class TelaFeedback extends ConsumerStatefulWidget {
  const TelaFeedback({super.key});
  @override
  ConsumerState<TelaFeedback> createState() => _TelaFeedbackState();
}

class _TelaFeedbackState extends ConsumerState<TelaFeedback> {
  final _texto = TextEditingController();
  final _form = GlobalKey<FormState>();
  late Future<bool> _acesso;
  bool _erro = false, _enviando = false;
  String? _tela;
  @override
  void initState() {
    super.initState();
    _acesso = ref.read(apiProvider).podeLerFeedbacks();
  }

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_enviando || !_form.currentState!.validate()) return;
    setState(() => _enviando = true);
    try {
      await ref
          .read(apiProvider)
          .enviarFeedback(
            _erro ? 'erro' : 'sugestao',
            _tela!,
            _texto.text.trim(),
          );
      if (!mounted) return;
      mostrarAviso(context, 'Feedback enviado. Obrigado pela ajuda!');
      context.pop();
    } catch (e) {
      if (mounted) {
        setState(() => _enviando = false);
        mostrarAviso(context, mensagemDoErro(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const Cabecalho(titulo: 'Feedback'),
    body: SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const AberturaDeSecao(
              titulo: 'Conta pra gente',
              descricao: 'O que podemos melhorar no ConnActions?',
            ),
            FutureBuilder<bool>(
              future: _acesso,
              builder: (context, s) {
                if (s.hasError) {
                  return TextButton(
                    onPressed: () => setState(
                      () => _acesso = ref.read(apiProvider).podeLerFeedbacks(),
                    ),
                    child: const Text('Tentar verificar acesso novamente'),
                  );
                }
                if (s.data != true) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: ListTile(
                    tileColor: Cores.menta.withValues(alpha: .55),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    leading: const Icon(Icons.inbox_outlined),
                    title: const Text('Feedbacks recebidos'),
                    subtitle: const Text('Equipe de desenvolvimento'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _enviando
                        ? null
                        : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const _Caixa(),
                            ),
                          ),
                  ),
                );
              },
            ),
            Row(
              children: [
                for (final erro in [false, true])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Semantics(
                        selected: erro == _erro,
                        button: true,
                        child: Material(
                          color: erro == _erro
                              ? (erro ? Cores.damasco : Cores.lilas)
                              : Cores.de(context).superficieContainer,
                          borderRadius: BorderRadius.circular(20),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: _enviando
                                ? null
                                : () => setState(() => _erro = erro),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 16,
                                horizontal: 4,
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    erro
                                        ? Icons.bug_report_outlined
                                        : Icons.lightbulb_outline,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    erro ? 'Relatar erro' : 'Sugerir melhoria',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            DropdownButtonFormField<String>(
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Em qual tela?'),
              items: [
                for (final t in [
                  'Login e cadastro',
                  'Turmas',
                  'Gerenciar turma',
                  'Desafios',
                  'Fotos e comentários',
                  'Ideias',
                  'Diários',
                  'Comunidades',
                  'Perfil',
                  'Notificações',
                  'Outra / app em geral',
                ])
                  DropdownMenuItem(value: t, child: Text(t)),
              ],
              onChanged: _enviando ? null : (t) => _tela = t,
              validator: (v) => v == null ? 'Escolha uma tela.' : null,
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _texto,
              enabled: !_enviando,
              minLines: 5,
              maxLines: 10,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                alignLabelWithHint: true,
                labelText: _erro ? 'O que aconteceu?' : 'Qual é a sua ideia?',
                hintText: _erro
                    ? 'O que você fez e o que esperava que acontecesse?'
                    : 'Como essa mudança ajudaria sua turma?',
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Escreva uma mensagem.'
                  : v.trim().runes.length > 2000
                  ? 'Reduza a mensagem para 2.000 caracteres.'
                  : null,
            ),
            const SizedBox(height: 8),
            const Text(
              'Somente a equipe de desenvolvimento verá sua mensagem e seu @. Não inclua senhas ou dados sensíveis.',
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _enviando ? null : _enviar,
              icon: const Icon(Icons.send_rounded),
              label: Text(_enviando ? 'Enviando…' : 'Enviar feedback'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Caixa extends ConsumerStatefulWidget {
  const _Caixa();
  @override
  ConsumerState<_Caixa> createState() => _CaixaState();
}

class _CaixaState extends ConsumerState<_Caixa> {
  final _itens = <Relato>[];
  int? _antes;
  bool _ocupada = false;
  String? _falha;
  @override
  void initState() {
    super.initState();
    _ler();
  }

  Future<void> _ler({bool mais = false}) async {
    if (_ocupada) return;
    setState(() {
      _ocupada = true;
      _falha = null;
    });
    try {
      final pagina = await ref
          .read(apiProvider)
          .listarFeedbacks(antes: mais ? _antes : null);
      if (!mounted) return;
      if (!mais) _itens.clear();
      _itens.addAll(pagina.itens);
      _antes = pagina.proximo;
    } catch (e) {
      _falha = mensagemDoErro(e);
    } finally {
      if (mounted) {
        setState(() => _ocupada = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const Cabecalho(titulo: 'Feedbacks recebidos'),
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: () => _ler(),
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          itemCount: _itens.length + 1,
          itemBuilder: (context, i) {
            if (i == _itens.length) {
              if (_ocupada) {
                return const Center(child: CircularProgressIndicator());
              }
              if (_falha != null) {
                return Column(
                  children: [
                    Text(_falha!),
                    TextButton(
                      onPressed: () => _ler(mais: _antes != null),
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                );
              }
              if (_itens.isEmpty) {
                return const Center(
                  child: Text('Nenhum feedback recebido ainda.'),
                );
              }
              if (_antes == null) return const SizedBox.shrink();
              return OutlinedButton(
                onPressed: () => _ler(mais: true),
                child: const Text('Carregar mais'),
              );
            }
            final item = _itens[i];
            final erro = item.tipo == 'erro';
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: (erro ? Cores.damasco : Cores.lilas).withValues(
                  alpha: .36,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        erro
                            ? Icons.bug_report_outlined
                            : Icons.lightbulb_outline,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "${erro ? 'Erro' : 'Sugestão'} · ${item.tela}",
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SelectableText(item.mensagem),
                  const SizedBox(height: 14),
                  Text(
                    "@${item.autor} · ${DateFormat('dd/MM/yyyy HH:mm').format(item.data)}",
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

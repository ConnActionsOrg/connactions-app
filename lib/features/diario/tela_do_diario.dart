import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../api/mensagens.dart';
import '../../api/modelos/capa_do_diario.dart';
import '../../api/modelos/reacao.dart';
import '../../api/modelos/turma.dart';
import '../../app/relogio.dart';
import '../../app/dependencias.dart';
import '../../app/sessao.dart';
import '../perfil/perfil_da_pessoa.dart';
import '../comunidade/comunidade.dart';
import '../../design/medidas.dart';
import '../../design/widgets/aviso.dart';
import '../../design/widgets/botao_carregar_mais.dart';
import '../../design/widgets/cabecalho.dart';

import '../../design/widgets/estado_de_erro.dart';
import '../../design/widgets/estado_vazio.dart';

import '../turmas/turmas.dart';
import 'cartao_da_capa.dart';
import 'cartao_do_diario.dart';
import 'diario.dart';
import 'competicao.dart';
import 'folha_de_comentarios.dart';
import 'folha_de_personalizar.dart';

class TelaDoDiario extends ConsumerWidget {
  const TelaDoDiario({super.key, this.id});
  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final turma = id == null
        ? ref.watch(turmaAtivaProvider)
        : ref.watch(turmasProvider).value?.where((t) => t.id == id).firstOrNull;
    return Scaffold(
      appBar: Cabecalho(titulo: turma?.nome),
      body: turma == null
          ? const EstadoVazio(
              icone: Symbols.auto_stories,
              titulo: 'O diário começa vazio',
              texto: 'Cada atividade encerrada vira uma memória da turma aqui.',
            )
          : _ComTurma(turma: turma),
    );
  }
}

String _mes(BuildContext context, DateTime? data) => data == null
    ? ''
    : MaterialLocalizations.of(context).formatMonthYear(data.toLocal());
bool _aniversario(DateTime? data, DateTime agora) {
  final d = data?.toLocal();
  return d != null &&
      d.year == agora.year - 1 &&
      d.month == agora.month &&
      d.day == agora.day;
}

class _ComTurma extends ConsumerWidget {
  const _ComTurma({required this.turma});

  final Turma turma;

  /// O chip já mudou no cartão; se a API recusar, ele volta e o aviso explica. O aviso é da tela: a
  /// folha dos seis tipos já fechou quando a escolha chega aqui.
  Future<void> _reagir(
    BuildContext context,
    WidgetRef ref,
    String atividadeId,
    TipoDeReacao tipo,
  ) async {
    try {
      await ref
          .read(diarioProvider(turma.id).notifier)
          .alternarReacao(atividadeId, tipo);
    } catch (e) {
      if (context.mounted) mostrarAviso(context, mensagemDoErro(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pagina = ref.watch(diarioProvider(turma.id));
    final competicao = turma.competitiva || turma.temCompeticao;
    final placar = competicao ? ref.watch(placarProvider(turma.id)) : null;
    final agora = ref.watch(relogioProvider)();
    final itens = pagina.value?.itens;
    final capa = pagina.value?.capa;
    final erro = pagina.error;
    final List<Widget> corpo;
    if (itens == null && erro != null) {
      corpo = [
        EstadoDeErro(
          mensagem: mensagemDoErro(erro),
          aoTentarDeNovo: () => ref.invalidate(diarioProvider(turma.id)),
        ),
      ];
    } else if (itens == null) {
      corpo = [const Center(child: CircularProgressIndicator())];
    } else if (itens.isEmpty) {
      corpo = [
        EstadoVazio(
          icone: Symbols.auto_stories,
          titulo: 'O diário da turma começa vazio',
          texto:
              'As atividades encerradas de ${turma.emoji} ${turma.nome} vão aparecer aqui.',
        ),
      ];
    } else {
      corpo = [
        for (final (i, item) in itens.indexed) ...[
          if (i == 0 ||
              _mes(context, itens[i - 1].atividade.encerradaEm) !=
                  _mes(context, item.atividade.encerradaEm))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                _mes(context, item.atividade.encerradaEm),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          if (_aniversario(item.atividade.encerradaEm, agora))
            const ListTile(
              leading: Icon(Icons.history),
              title: Text('Neste dia, há um ano'),
            ),
          CartaoDoDiario(
            item: item,
            competicao: placar?.value?.rodadas[item.atividade.id],
            meuId: ref.watch(perfilAtualProvider).value?.id,
            apagar: (id) async {
              await ref.read(apiProvider).apagarRegistro(id);
              if (context.mounted) {
                ref.invalidate(diarioProvider(turma.id));
                ref.invalidate(placarProvider(turma.id));
                ref.invalidate(atividadesFeitasProvider);
                ref.invalidate(comunidadeProvider);
              }
            },
            agora: agora,
            paleta: capa?.paleta ?? PaletaDoDiario.padrao,
            aoReagir: (tipo) => _reagir(context, ref, item.atividade.id, tipo),
            aoAbrirComentarios: () => mostrarFolhaDeComentarios(
              context,
              turmaId: turma.id,
              atividadeId: item.atividade.id,
            ),
          ),
          const SizedBox(height: Espacos.md),
        ],
        if (pagina.value?.proximo != null)
          BotaoCarregarMais(
            aoCarregar: () =>
                ref.read(diarioProvider(turma.id).notifier).carregarMais(),
          ),
      ];
    }
    return RefreshIndicator(
      onRefresh: () async {
        try {
          ref.invalidate(turmasProvider);
          ref.invalidate(diarioProvider(turma.id));
          ref.invalidate(placarProvider(turma.id));
          await ref.read(diarioProvider(turma.id).future);
        } catch (e) {
          if (context.mounted) mostrarAviso(context, mensagemDoErro(e));
        }
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          Espacos.margemDaTela,
          Espacos.md,
          Espacos.margemDaTela,
          Espacos.xl,
        ),
        children: [
          if (capa != null) ...[
            CartaoDaCapa(
              capa: capa,
              turma: turma,
              aoPersonalizar: () =>
                  mostrarFolhaDePersonalizar(context, turma: turma, capa: capa),
            ),
            const SizedBox(height: Espacos.xl),
          ],
          if (placar != null) PainelRanking(turma: turma.id, dados: placar),
          ...corpo,
        ],
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/mensagens.dart';
import '../../api/modelos/atividade.dart';
import '../../api/modelos/registro.dart';
import '../../app/dependencias.dart';
import '../../app/sessao.dart';
import '../../design/cores.dart';
import '../../design/widgets/avatar.dart';
import '../../design/widgets/aviso.dart';
import '../../design/widgets/foto_da_api.dart';
import '../atividades/foto_para_ver.dart';
import '../atividades/visualizador_de_fotos.dart';
import '../turmas/turmas.dart';

typedef DadosPlacar = Map<String, dynamic>;

class RodadaCompetitiva {
  RodadaCompetitiva(DadosPlacar j, DateTime agora)
    : titulo = j['titulo'] as String,
      aberta = j['aberta'] == true,
      fim = j['fim'] == null
          ? null
          : DateTime.now().add(
              DateTime.parse(j['fim'] as String).difference(agora),
            ),
      meuVoto = j['meu_voto'] as String?,
      votos = Map<String, int>.from(j['votos'] as Map? ?? {});
  final String titulo;
  final bool aberta;
  final DateTime? fim;
  final String? meuVoto;
  final Map<String, int> votos;
}

class Pontuacao {
  Pontuacao(DadosPlacar j)
    : nome = j['nome'],
      handle = j['handle'],
      foto = j['foto_url'];
  final String nome, handle;
  final String? foto;
  final linhas = <DadosPlacar>[];
  int pontos = 0;
  int lugar = 0;
}

class Placar {
  Placar(DadosPlacar j)
    : mes = j['mes'],
      extrato = (j['extrato'] as List).cast<DadosPlacar>() {
    final agora = DateTime.parse(j['agora']);
    for (final r in j['rodadas']) {
      rodadas[r['id']] = RodadaCompetitiva(r, agora);
    }
  }
  final String mes;
  final List<DadosPlacar> extrato;
  final rodadas = <String, RodadaCompetitiva>{};
  List<String> get meses =>
      ({mes, for (final e in extrato) e['mes'] as String}.toList()
        ..sort((a, b) => b.compareTo(a)));
  List<Pontuacao> classificar(String periodo) {
    final porPessoa = <String, Pontuacao>{};
    for (final e in extrato) {
      if (periodo != 'geral' && e['mes'] != periodo) continue;
      final p = porPessoa.putIfAbsent(e['pessoa'], () => Pontuacao(e));
      p.linhas.add(e);
      for (final k in _motivos.keys) {
        p.pontos += e[k] as int;
      }
    }
    final lista = porPessoa.values.toList()
      ..sort(
        (a, b) => a.pontos == b.pontos
            ? a.handle.compareTo(b.handle)
            : b.pontos.compareTo(a.pontos),
      );
    for (final (i, p) in lista.indexed) {
      p.lugar = i > 0 && p.pontos == lista[i - 1].pontos
          ? lista[i - 1].lugar
          : i + 1;
    }
    return lista;
  }
}

const _motivos = {
  'participacao': 'participação',
  'proposta': 'proposta',
  'voto': 'voto',
  'premio': 'pódio',
};

final placarProvider = FutureProvider.autoDispose.family<Placar, String>((
  ref,
  turma,
) async {
  ref.watch(perfilAtualProvider.select((s) => s.value?.id));
  final dados = Placar(await ref.watch(apiProvider).ranking(turma));
  if (ref.mounted) {
    final prazos =
        dados.rodadas.values.where((r) => r.aberta).map((r) => r.fim!).toList()
          ..sort();
    if (prazos.isNotEmpty) {
      final timer = Timer(
        prazos.first.difference(DateTime.now()) + const Duration(seconds: 1),
        () {
          ref.invalidate(turmasProvider);
          ref.invalidateSelf();
        },
      );
      ref.onDispose(timer.cancel);
    }
  }
  return dados;
}, retry: (_, _) => null);

class PainelRanking extends ConsumerStatefulWidget {
  const PainelRanking({super.key, required this.turma, required this.dados});
  final String turma;
  final AsyncValue<Placar> dados;
  @override
  ConsumerState<PainelRanking> createState() => _PainelRankingState();
}

class _PainelRankingState extends ConsumerState<PainelRanking> {
  String? filtro;
  bool todos = false;
  @override
  Widget build(BuildContext context) {
    final placar = widget.dados.value;
    if (placar == null) {
      if (widget.dados.hasError) {
        return TextButton.icon(
          icon: const Icon(Icons.refresh),
          onPressed: () => ref.invalidate(placarProvider(widget.turma)),
          label: const Text('Recarregar ranking'),
        );
      }
      return const LinearProgressIndicator();
    }
    final meses = [...placar.meses, 'geral'];
    final atual = meses.contains(filtro) ? filtro! : placar.mes;
    final lista = placar.classificar(atual);
    final pendentes = placar.rodadas.values.where((r) => r.aberta).length;
    final podio = lista.where((p) => p.lugar <= 3).length;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Cores.lilas, Cores.pervinca]),
            ),
            child: Theme(
              data: ThemeData.light(),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.emoji_events_rounded,
                        color: Color(0xff321b3a),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Ranking da turma',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Color(0xff321b3a),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Como ganhar pontos',
                        color: const Color(0xff321b3a),
                        icon: const Icon(Icons.info_outline),
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (c) => AlertDialog(
                            title: const Text('Como ganhar pontos'),
                            content: const SingleChildScrollView(
                              child: Text(
                                'Participar +10 · Propor com fotos +5 · Votar +2\n\nPódio das fotos mais votadas\n1º +15   2º +8   3º +5\n\nTodos os autores recebem a mesma pontuação. Cada pessoa ganha participação uma vez e só o melhor prêmio por desafio. Empates dividem a posição. Fotos sem votos não recebem prêmio.\n\nO mês é o do encerramento do desafio, no horário de Brasília. Voto e prêmio entram após 24 horas. Fotos removidas deixam de contar.',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(c),
                                child: const Text('Entendi'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: atual,
                      dropdownColor: Colors.white,
                      iconEnabledColor: const Color(0xff321b3a),
                      style: const TextStyle(
                        fontSize: 16,
                        color: Color(0xff321b3a),
                        fontWeight: FontWeight.w600,
                      ),
                      items: [
                        for (final m in meses)
                          DropdownMenuItem(
                            value: m,
                            child: Text(
                              m == 'geral'
                                  ? 'Geral · todos os meses'
                                  : MaterialLocalizations.of(
                                      context,
                                    ).formatMonthYear(DateTime.parse('$m-01')),
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() {
                        filtro = v;
                        todos = false;
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (lista.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Ainda não há pontos neste período. Os desafios com fotos contam quando terminam.',
              ),
            ),
          for (final p in lista.take(todos ? lista.length : podio))
            ListTile(
              leading: CircleAvatar(
                backgroundColor: switch (p.lugar) {
                  1 => const Color(0xffffdc87),
                  2 => Cores.ceu,
                  3 => Cores.damasco,
                  _ => Cores.menta,
                },
                foregroundColor: const Color(0xff321b3a),
                child: Text('${p.lugar}º'),
              ),
              title: Text(p.nome, overflow: TextOverflow.ellipsis),
              subtitle: Text('@${p.handle}', overflow: TextOverflow.ellipsis),
              trailing: Text(
                '${p.pontos} pts',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              onTap: () => showModalBottomSheet<void>(
                context: context,
                showDragHandle: true,
                builder: (c) => SafeArea(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      ListTile(
                        leading: Avatar(
                          nome: p.nome,
                          fotoUrl: p.foto,
                          tamanho: 42,
                        ),
                        title: Text(p.nome),
                        subtitle: Text('${p.pontos} pontos'),
                      ),
                      for (final e in p.linhas)
                        ListTile(
                          title: Text(e['titulo']),
                          subtitle: Text(
                            [
                              for (final k in _motivos.keys)
                                if (e[k] > 0) '+${e[k]} ${_motivos[k]}',
                            ].join(' · '),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          if (lista.length > podio)
            TextButton(
              onPressed: () => setState(() => todos = !todos),
              child: Text(todos ? 'Ver pódio' : 'Ver ranking completo'),
            ),
          if (pendentes > 0)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                pendentes == 1
                    ? 'Uma votação aberta logo abaixo'
                    : '$pendentes votações abertas logo abaixo',
              ),
            ),
        ],
      ),
    );
  }
}

class Votacao extends ConsumerStatefulWidget {
  const Votacao({
    super.key,
    required this.atividade,
    required this.rodada,
    required this.eu,
  });
  final Atividade atividade;
  final RodadaCompetitiva rodada;
  final String? eu;
  @override
  ConsumerState<Votacao> createState() => _VotacaoState();
}

class _VotacaoState extends ConsumerState<Votacao> {
  bool salvando = false;
  Future<void> votar(Registro foto) async {
    setState(() => salvando = true);
    final a = widget.atividade;
    try {
      await ref.read(apiProvider).votar(a.id, foto.id);
      if (!mounted) return;
      ref.invalidate(placarProvider(a.turmaId));
      mostrarAviso(
        context,
        'Voto salvo. Você pode mudar até o fim da votação.',
      );
    } catch (e) {
      if (mounted) {
        ref.invalidate(placarProvider(a.turmaId));
        mostrarAviso(context, mensagemDoErro(e));
      }
    } finally {
      if (mounted) setState(() => salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.rodada;
    final fotos = widget.atividade.registros;
    final maior = r.votos.values.fold<int>(0, (a, b) => a > b ? a : b);
    final vencedoras = [
      for (final f in fotos)
        if (maior > 0 && r.votos[f.id] == maior) f,
    ];
    bool propria(Registro f) => f.participantes.any((p) => p.id == widget.eu);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: const Color(0xffffe5a5),
        borderRadius: BorderRadius.circular(18),
      ),
      child: DefaultTextStyle(
        style: const TextStyle(color: Color(0xff321b3a), fontSize: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              r.aberta
                  ? 'Vote no melhor post'
                  : r.fim == null
                  ? 'Participação registrada · sem disputa'
                  : maior == 0
                  ? 'Votação encerrada sem votos'
                  : vencedoras.length == 1
                  ? '🏆 Post vencedor'
                  : '🏆 Empate no primeiro lugar',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
            if (r.aberta) ...[
              StreamBuilder(
                stream: Stream.periodic(const Duration(minutes: 1), (n) => n),
                builder: (context, snapshot) {
                  final diff = r.fim!.difference(DateTime.now());
                  return Text(
                    diff.isNegative
                        ? 'Apurando votos…'
                        : 'Voto secreto · restam ${diff.inHours}h ${diff.inMinutes % 60}min',
                  );
                },
              ),
              Text(
                fotos.every(propria)
                    ? 'Você participou de todas as fotos e não pode votar nelas.'
                    : 'Escolha uma foto. Você pode mudar seu voto até o fim.',
              ),
            ],
            for (final f
                in r.aberta
                    ? fotos
                    : [
                        ...vencedoras,
                        ...fotos.where((f) => !vencedoras.contains(f)),
                      ])
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Ampliar foto de ${f.autor.nome}',
                      child: InkWell(
                        onTap: () => mostrarVisualizadorDeFotos(
                          context,
                          fotos: fotos.map(FotoParaVer.doRegistro).toList(),
                          indiceInicial: fotos.indexOf(f),
                          agora: DateTime.now(),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: fotoDaApi(
                            f.miniaturaUrl,
                            width: 54,
                            height: 54,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.image_outlined),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        f.participantes.map((p) => p.nome).join(' · '),
                      ),
                    ),
                    if (r.fim == null)
                      const SizedBox.shrink()
                    else if (!r.aberta)
                      Text(
                        '${vencedoras.contains(f) ? '🏆 ' : ''}${r.votos[f.id] ?? 0} ${r.votos[f.id] == 1 ? 'voto' : 'votos'}',
                      )
                    else if (propria(f))
                      const Text('Sua foto')
                    else if (r.meuVoto == f.id)
                      const Text('✓ Seu voto')
                    else
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(72, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        onPressed: salvando || widget.eu == null
                            ? null
                            : () => votar(f),
                        child: const Text('Votar'),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

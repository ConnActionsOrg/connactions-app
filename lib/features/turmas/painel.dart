import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/modelos/capa_do_diario.dart';
import '../../api/modelos/turma.dart';
import '../../app/sessao.dart';
import '../../design/cores.dart';
import '../../design/widgets/abertura_de_secao.dart';
import '../../design/widgets/avatar.dart';
import '../../design/widgets/foto_da_api.dart';
import '../../design/widgets/cabecalho.dart';
import '../atividades/atividade_aberta.dart';
import 'gestao.dart';
import 'turma_ativa.dart';
import 'turmas.dart';

const _tons = [
  Cores.lilas,
  Cores.damasco,
  Cores.menta,
  Cores.ceu,
  Cores.coral,
  Cores.pervinca,
];
const _sol = Color(0xffffdf86);
const _tinta = Color(0xff301839);
BoxDecoration _papel(Color cor) => BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color.lerp(cor, Colors.white, .45)!, cor],
  ),
  borderRadius: BorderRadius.circular(26),
);

Future<void> _atualizar(BuildContext context, WidgetRef ref) async {
  ref.invalidate(turmasProvider);
  try {
    await ref.read(turmasProvider.future);
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível atualizar as turmas.')),
      );
    }
  }
}

class AtalhoPerfil extends ConsumerWidget {
  const AtalhoPerfil({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(perfilAtualProvider).value;
    return IconButton(
      tooltip: 'Meu perfil',
      onPressed: () => context.go('/perfil'),
      icon: p == null
          ? const Icon(Icons.person_outline)
          : Avatar(nome: p.nome, fotoUrl: p.fotoUrl, tamanho: 38),
    );
  }
}

class Painel extends ConsumerWidget {
  const Painel({super.key, required this.turmas});
  final List<Turma> turmas;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eu = ref.watch(perfilAtualProvider).value?.id;
    final minhas =
        turmas
            .where(
              (t) =>
                  t.vezDe.id == eu && t.desafio == null && t.proporAte != null,
            )
            .toList()
          ..sort((a, b) => a.proporAte!.compareTo(b.proporAte!));
    return RefreshIndicator(
      onRefresh: () => _atualizar(context, ref),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          const AberturaDeSecao(
            titulo: 'Bora fazer\nalgo juntos?',
            descricao: 'Um lugar para as suas turmas.',
          ),
          for (final t in minhas)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                decoration: _papel(_sol),
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'SUA VEZ DE PROPOR',
                            style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 1.3,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            t.nome,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          FittedBox(child: Contador(t, grande: true)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(86, 46),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: () => context.push('/turmas/${t.id}/propor'),
                      child: const Text('Propor'),
                    ),
                  ],
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Suas turmas',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton.filled(
                tooltip: 'Criar ou entrar em turma',
                icon: const Icon(Icons.add),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  builder: (c) => SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final (rota, nome, icone) in [
                          ('nova', 'Criar turma', Icons.group_add_outlined),
                          ('entrar', 'Entrar com código', Icons.key_outlined),
                        ])
                          ListTile(
                            leading: Icon(icone),
                            title: Text(nome),
                            onTap: () {
                              Navigator.pop(c);
                              context.push('/turmas/$rota');
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          for (final (i, t) in turmas.indexed)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Material(
                color: Colors.transparent,
                child: Ink(
                  decoration: _papel(_tons[i % _tons.length]),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(26),
                    onTap: () {
                      ref
                          .read(turmaAtivaIdProvider.notifier)
                          .definir(t.id)
                          .ignore();
                      ref.invalidate(atividadeAbertaProvider(t.id));
                      context.push('/feed/${t.id}');
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              if (t.fotoUrl != null) ...[
                                Avatar(
                                  nome: t.nome,
                                  fotoUrl: t.fotoUrl,
                                  tamanho: 44,
                                ),
                                const SizedBox(width: 10),
                              ],
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.nome,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleLarge,
                                    ),
                                    Text(t.membrosPorExtenso),
                                    if (t.votando)
                                      TextButton.icon(
                                        onPressed: () =>
                                            context.push('/diario/${t.id}'),
                                        icon: const Icon(
                                          Icons.how_to_vote_outlined,
                                          size: 17,
                                        ),
                                        label: const Text('Votar no Diário'),
                                      ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                          if (t.participantes.isNotEmpty) Orbita(turma: t),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white70,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t.desafio == null
                                            ? 'RODÍZIO'
                                            : 'DESAFIO ATIVO',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          letterSpacing: 1,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        t.desafio ??
                                            (t.vezDe.id == eu
                                                ? 'Sua vez de propor'
                                                : 'Vez de ${t.vezDe.primeiroNome}'),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.schedule, size: 16),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Contador(t),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class Orbita extends StatelessWidget {
  const Orbita({super.key, required this.turma, this.nomes = false});
  final Turma turma;
  final bool nomes;
  @override
  Widget build(BuildContext context) {
    final pessoas = turma.participantes;
    final duas = pessoas.length > 3;
    return SizedBox(
      height: (nomes ? 84.0 : 55.0) * (duas ? 2 : 1),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: CustomPaint(painter: _Lacos())),
          for (final (i, p) in pessoas.indexed)
            Align(
              alignment: Alignment(
                duas ? (i % 3 - 1) * .78 : (i - (pessoas.length - 1) / 2) * .76,
                duas ? (i < 3 ? -.85 : .85) : 0,
              ),
              child: SizedBox(
                width: 74,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Avatar(
                          nome: p.nome,
                          fotoUrl: p.fotoUrl,
                          tamanho: nomes ? 50 : 40,
                        ),
                      ),
                    ),
                    if (nomes)
                      Text(
                        p.primeiroNome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Lacos extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final tinta = Paint()
      ..shader = const LinearGradient(
        colors: [Cores.pervinca, Cores.coral, _sol, Cores.menta, Cores.ceu],
      ).createShader(Offset.zero & size)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(.16 * w, .28 * h)
        ..cubicTo(.33 * w, 0, .55 * w, .43 * h, .81 * w, .23 * h)
        ..cubicTo(w, .08 * h, 1.03 * w, .95 * h, .78 * w, .76 * h)
        ..cubicTo(.51 * w, .55 * h, .4 * w, .98 * h, .16 * w, .76 * h)
        ..cubicTo(0, .67 * h, 0, .24 * h, .16 * w, .28 * h),
      tinta,
    );
  }

  @override
  bool shouldRepaint(_Lacos old) => false;
}

class CabecaDaTurma extends ConsumerWidget {
  const CabecaDaTurma({super.key, required this.turma});
  final Turma turma;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final admin = turma.administra(ref.watch(perfilAtualProvider).value?.id);
    return Column(
      children: [
        Text(
          '${turma.membrosPorExtenso} · juntos desde ${turma.criadoEm.toLocal().year}',
        ),
        if (turma.participantes.isNotEmpty) Orbita(turma: turma, nomes: true),
        TextButton.icon(
          onPressed: () => context.push('/turmas/${turma.id}'),
          icon: Icon(
            admin ? Icons.admin_panel_settings_outlined : Icons.group_outlined,
          ),
          label: Text(admin ? 'Gerenciar turma' : 'Ver participantes'),
        ),
        if (turma.competitiva || turma.temCompeticao)
          OutlinedButton.icon(
            onPressed: () => context.push('/diario/${turma.id}'),
            icon: const Icon(Icons.emoji_events_outlined),
            label: Text(
              turma.votando ? 'Votação e ranking' : 'Ranking da turma',
            ),
          ),
        Row(
          children: [
            for (final (label, rota) in [
              ('Desafio', ''),
              ('Ideias', '/turmas/${turma.id}/ideias'),
              ('Diário', '/diario/${turma.id}'),
            ])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Material(
                    color: rota.isEmpty ? _tinta : const Color(0xfff0ebfc),
                    borderRadius: BorderRadius.circular(24),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: rota.isEmpty ? null : () => context.push(rota),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: rota.isEmpty ? Colors.white : _tinta,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class Estante extends ConsumerWidget {
  const Estante({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dados = ref.watch(turmasProvider);
    final lista = dados.value;
    return Scaffold(
      appBar: const Cabecalho(acoes: [AtalhoPerfil()]),
      body: RefreshIndicator(
        onRefresh: () => _atualizar(context, ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          children: [
            const AberturaDeSecao(
              titulo: 'O que a gente\nviveu junto.',
              descricao: 'Um diário para cada turma.',
            ),
            if (lista == null)
              dados.hasError
                  ? TextButton(
                      onPressed: () => ref.invalidate(turmasProvider),
                      child: const Text('Tentar de novo'),
                    )
                  : const Center(child: CircularProgressIndicator())
            else if (lista.isEmpty)
              const Text('O diário começa vazio')
            else
              LayoutBuilder(
                builder: (context, box) => Wrap(
                  spacing: 16,
                  runSpacing: 22,
                  children: [
                    for (final (i, t) in lista.indexed)
                      SizedBox(
                        width: ((box.maxWidth - 16) / 2).clamp(0.0, 235.0),
                        child: _Livro(t, i),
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

class _Livro extends StatelessWidget {
  const _Livro(this.t, this.i);
  final Turma t;
  final int i;
  @override
  Widget build(BuildContext context) {
    final cor = switch (t.diarioPaleta) {
      'ambar' => _sol,
      'salvia' => Cores.menta,
      'terracota' => Cores.damasco,
      _ => _tons[i % _tons.length],
    };
    final foto = t.fotoUrl;
    return Material(
      elevation: 4,
      shadowColor: Colors.black38,
      color: cor,
      borderRadius: const BorderRadius.horizontal(
        left: Radius.circular(5),
        right: Radius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/diario/${t.id}'),
        child: Container(
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: Colors.black12, width: 9)),
          ),
          padding: const EdgeInsets.fromLTRB(12, 20, 10, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Transform.rotate(
                  angle: i.isEven ? -.08 : .07,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.topCenter,
                    children: [
                      Container(
                        color: Colors.white,
                        padding: const EdgeInsets.fromLTRB(6, 6, 6, 14),
                        child: AspectRatio(
                          aspectRatio: 1.2,
                          child: foto == null
                              ? Center(
                                  child: Text(
                                    t.emoji,
                                    style: const TextStyle(fontSize: 36),
                                  ),
                                )
                              : fotoDaApi(
                                  foto,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      Center(child: Text(t.emoji)),
                                ),
                        ),
                      ),
                      const Positioned(
                        top: -6,
                        child: ColoredBox(
                          color: Color(0xbffff2c8),
                          child: SizedBox(width: 52, height: 17),
                        ),
                      ),
                      Positioned(
                        bottom: -6,
                        right: -5,
                        child: Text(
                          StickerDoDiario.doSlug(t.diarioSticker ?? '').glifo,
                          style: const TextStyle(fontSize: 26),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 15),
              Text(
                t.diarioTitulo ?? t.nome,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              Text(
                t.diarioTitulo == null ? 'Desde ${t.criadoEm.year}' : t.nome,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(
                t.memorias == 1 ? '1 memória' : '${t.memorias} memórias',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

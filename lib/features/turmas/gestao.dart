import 'dart:async';
import '../../app/relogio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../api/mensagens.dart';
import '../../api/modelos/atividade.dart';
import '../../api/modelos/turma.dart';
import '../../app/dependencias.dart';
import '../../app/seletor_de_foto.dart';
import '../../app/sessao.dart';
import '../../design/widgets/aviso.dart';
import '../atividades/atividade_aberta.dart';
import 'detalhe_da_turma.dart';

String _quando(DateTime data) {
  final d = data.toLocal();
  String dois(int n) => n.toString().padLeft(2, '0');
  return '${dois(d.day)}/${dois(d.month)} às ${dois(d.hour)}:${dois(d.minute)}';
}

Future<bool> _confirmar(
  BuildContext context,
  String titulo,
  String corpo,
  String acao,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(titulo),
        content: Text(corpo),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(acao),
          ),
        ],
      ),
    ) ??
    false;

Future<void> _alterar(
  BuildContext context,
  WidgetRef ref,
  Turma turma,
  Map<String, Object?> dados,
  String aviso,
) async {
  final api = ref.read(apiProvider);
  try {
    if (dados['acao'] == 'foto') {
      final foto = await ref
          .read(seletorDeFotoProvider)
          .escolher(OrigemDaFoto.galeria);
      if (foto == null || !context.mounted) return;
      await api.trocarFotoTurma(turma.id, foto);
    } else {
      await api.gerirTurma(turma.id, dados);
    }
  } catch (e) {
    aviso = mensagemDoErro(e);
  }
  if (!context.mounted) return;
  mostrarAviso(context, aviso);
  invalidarRodada(ref.invalidate, turma.id);
  ref.invalidate(turmaDetalheProvider(turma.id));
}

// Uma consulta após o ciclo de um minuto do agendador, inclusive se a tela ficou aberta.
final _relerVez = Provider.autoDispose
    .family<void, ({String id, DateTime prazo})>((ref, vez) {
      final espera =
          vez.prazo.difference(ref.watch(relogioProvider)()) +
          const Duration(seconds: 65);
      final timer = Timer(
        espera.isNegative ? const Duration(minutes: 1) : espera,
        () {
          ref.invalidateSelf();
          invalidarRodada(ref.invalidate, vez.id);
          ref.invalidate(turmaDetalheProvider(vez.id));
        },
      );
      ref.onDispose(timer.cancel);
    });

final _agora = StreamProvider.autoDispose<DateTime>((ref) {
  final ler = ref.watch(relogioProvider);
  return Stream.periodic(const Duration(seconds: 1), (_) => ler());
});

class Contador extends ConsumerWidget {
  const Contador(this.turma, {super.key, this.grande = false});
  final Turma turma;
  final bool grande;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ate = turma.desafio == null ? turma.proporAte : turma.finalizaEm;
    if (ate == null) {
      return Text(turma.desafio == null ? 'A definir' : 'Sem prazo');
    }
    ref.watch(_relerVez((id: turma.id, prazo: ate)));
    final falta = ate.difference(
      ref.watch(_agora).value ?? ref.watch(relogioProvider)(),
    );
    String n(int v) => v.toString().padLeft(2, '0');
    final tempo = falta.inSeconds <= 0
        ? 'Prazo esgotado'
        : falta.inDays > 0
        ? '${falta.inDays}d ${n(falta.inHours % 24)}h ${n(falta.inMinutes % 60)}m'
        : '${n(falta.inHours)}h ${n(falta.inMinutes % 60)}m ${n(falta.inSeconds % 60)}s';
    return Tooltip(
      message: _quando(ate),
      child: Text(
        tempo,
        style: TextStyle(
          fontSize: grande ? 23 : 13,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class PrazoDaVez extends ConsumerWidget {
  const PrazoDaVez({super.key, required this.turma});
  final Turma turma;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final limite = turma.proporAte;
    if (limite == null) return const SizedBox.shrink();
    ref.watch(_relerVez((id: turma.id, prazo: limite)));
    final id = ref.watch(perfilAtualProvider).value?.id;
    final minha = turma.vezDe.id == id;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white60,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const Text(
                  'TEMPO RESTANTE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                  ),
                ),
                Contador(turma, grande: true),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  borderRadius: BorderRadius.circular(9),
                  value:
                      limite
                          .difference(
                            ref.watch(_agora).value ??
                                ref.watch(relogioProvider)(),
                          )
                          .inSeconds
                          .clamp(0, 86400) /
                      86400,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Proposta até ${_quando(limite)}',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Text(
            turma.totalDeMembros == 1
                ? 'Você tem 24 horas. Enquanto estiver só, sua vez se renova.'
                : 'Cada vez dura 24 horas. Depois, a vez passa automaticamente.',
            textAlign: TextAlign.center,
          ),
          if (turma.totalDeMembros > 1 && (minha || turma.administra(id)))
            TextButton.icon(
              icon: const Icon(Icons.skip_next_rounded),
              onPressed: () async {
                if (await _confirmar(
                      context,
                      'Passar a vez?',
                      'A próxima pessoa terá 24 horas para propor um desafio. A ordem do rodízio será mantida.',
                      'Passar a vez',
                    ) &&
                    context.mounted) {
                  await _alterar(context, ref, turma, {
                    'acao': 'passar',
                    'propor_ate': limite.toUtc().toIso8601String(),
                  }, 'Vez passada!');
                }
              },
              label: Text(
                minha
                    ? 'Passar minha vez'
                    : 'Passar a vez de ${turma.vezDe.primeiroNome}',
              ),
            ),
        ],
      ),
    );
  }
}

class GestaoTurma extends ConsumerWidget {
  const GestaoTurma({
    super.key,
    required this.turma,
    required this.admin,
    required this.aberta,
    required this.carregando,
  });
  final Turma turma;
  final bool admin, carregando;
  final Atividade? aberta;
  Future<void> _nome(BuildContext context, WidgetRef ref) async {
    var texto = turma.nome;
    final nome = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Editar nome da turma'),
        content: TextFormField(
          initialValue: turma.nome,
          autofocus: true,
          maxLength: 40,
          onChanged: (v) => texto = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, texto.trim()),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (nome != null && nome != turma.nome && context.mounted) {
      await _alterar(context, ref, turma, {
        'acao': 'nome',
        'nome': nome,
      }, 'Nome atualizado.');
    }
  }

  Future<void> _prazo(BuildContext context, WidgetRef ref, Atividade a) async {
    final atual = a.prazo!.toLocal();
    final dia = await showDatePicker(
      context: context,
      firstDate: atual,
      initialDate: atual.add(const Duration(days: 1)),
      lastDate: DateTime(atual.year + 10, 12, 31),
      helpText: 'Prorrogar prazo',
    );
    if (dia == null || !context.mounted) return;
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(atual),
    );
    if (hora == null || !context.mounted) return;
    final novo = DateTime(dia.year, dia.month, dia.day, hora.hour, hora.minute);
    if (!novo.isAfter(atual)) {
      mostrarAviso(
        context,
        'Escolha um horário posterior a ${_quando(atual)}.',
      );
      return;
    }
    if (await _confirmar(
          context,
          'Prorrogar desafio?',
          '${a.titulo}\nDe ${_quando(atual)} para ${_quando(novo)}.',
          'Prorrogar',
        ) &&
        context.mounted) {
      await _alterar(context, ref, turma, {
        'acao': 'prorrogar',
        'atividade_id': a.id,
        'prazo': novo.toUtc().toIso8601String(),
      }, 'Prazo prorrogado.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = aberta;
    return Column(
      children: [
        if (admin)
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () => _nome(context, ref),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Editar nome'),
              ),
              TextButton.icon(
                onPressed: () => _alterar(context, ref, turma, {
                  'acao': 'foto',
                }, 'Foto atualizada.'),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Trocar foto'),
              ),
            ],
          ),
        if (admin)
          SwitchListTile.adaptive(
            secondary: const Icon(Icons.emoji_events_outlined),
            title: const Text('Modo competitivo'),
            subtitle: const Text(
              'Ativa votação e ranking no Diário a partir do próximo desafio.',
            ),
            value: turma.competitiva,
            onChanged: (ativo) async {
              if (await _confirmar(
                    context,
                    ativo ? 'Ativar competição?' : 'Voltar ao modo casual?',
                    ativo
                        ? 'Nos próximos desafios, a turma terá 24 horas para votar na foto favorita. Cada mês tem seu próprio ranking.'
                        : 'A mudança vale para os próximos desafios. Votações e resultados anteriores serão preservados.',
                    ativo ? 'Ativar' : 'Voltar ao casual',
                  ) &&
                  context.mounted) {
                await _alterar(context, ref, turma, {
                  'acao': 'competicao',
                  'competitiva': ativo,
                }, ativo ? 'Competição ativada!' : 'Modo casual ativado.');
              }
            },
          ),
        if (!carregando && a == null) PrazoDaVez(turma: turma),
        if (admin &&
            a != null &&
            a.prazo != null &&
            !a.prazoVenceu(DateTime.now()))
          OutlinedButton.icon(
            onPressed: () => _prazo(context, ref, a),
            icon: const Icon(Icons.more_time),
            label: Text('Prorrogar prazo • ${_quando(a.prazo!)}'),
          ),
      ],
    );
  }
}

class MenuMembro extends ConsumerWidget {
  const MenuMembro({super.key, required this.turma, required this.membro});
  final Turma turma;
  final Membro membro;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!turma.administra(ref.watch(perfilAtualProvider).value?.id)) {
      return const SizedBox.shrink();
    }
    final p = membro.pessoa;
    return PopupMenuButton<String>(
      tooltip: 'Gerir ${p.nome}',
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: 'transferir',
          child: Text('Transferir administração'),
        ),
        PopupMenuItem(value: 'remover', child: Text('Remover da turma')),
      ],
      onSelected: (acao) async {
        final remover = acao == 'remover';
        final efeito = p.id == turma.vezDe.id
            ? ' A vez passa ao próximo integrante e qualquer desafio ativo será encerrado.'
            : '';
        if (await _confirmar(
              context,
              remover ? 'Remover ${p.nome}?' : 'Transferir administração?',
              remover
                  ? 'O convite antigo será invalidado. As contribuições anteriores ficam na turma.$efeito'
                  : '${p.nome} será a única pessoa com poderes de administração. Você continuará na turma.',
              remover ? 'Remover' : 'Transferir',
            ) &&
            context.mounted) {
          await _alterar(
            context,
            ref,
            turma,
            {'acao': acao, 'pessoa_id': p.id},
            remover
                ? 'Participante removido. Convite renovado.'
                : 'Administração transferida.',
          );
        }
      },
    );
  }
}

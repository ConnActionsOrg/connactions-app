import 'competicao.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../design/widgets/foto_da_api.dart';
import '../../api/modelos/capa_do_diario.dart';
import '../../api/modelos/pagina_do_diario.dart';
import '../../api/modelos/reacao.dart';
import '../../design/cores.dart';
import '../../design/medidas.dart';
import '../../design/tipografia.dart';
import '../../design/widgets/etiqueta.dart';
import '../atividades/foto_para_ver.dart';
import '../atividades/visualizador_de_fotos.dart';
import 'faixa_de_reacoes.dart';

/// Uma encerrada no Diário: título, formato em sálvia (concluído), quem propôs e quando, a
/// descrição como citação, a faixa de miniaturas e, embaixo, as reações e os comentários.
class CartaoDoDiario extends StatelessWidget {
  const CartaoDoDiario({
    super.key,
    required this.item,
    this.competicao,
    this.meuId,
    this.apagar,
    required this.agora,
    required this.paleta,
    required this.aoReagir,
    required this.aoAbrirComentarios,
  });

  final ItemDoDiario item;
  final RodadaCompetitiva? competicao;
  final String? meuId;
  final Future<void> Function(String)? apagar;
  final DateTime agora;

  /// A paleta da capa: o chip da reação que a pessoa marcou herda as cores dela.
  final PaletaDoDiario paleta;
  final ValueChanged<TipoDeReacao> aoReagir;
  final VoidCallback aoAbrirComentarios;

  static final _formatoDaData = DateFormat("d 'de' MMMM", 'pt_BR');

  @override
  Widget build(BuildContext context) {
    final cores = Cores.de(context);
    final tipografia = Tipografia.de(context);
    final atividade = item.atividade;
    final encerradaEm = atividade.encerradaEm ?? atividade.lancadaEm;
    final fotos = atividade.registros;
    return Container(
      decoration: BoxDecoration(
        color: cores.superficieMaisBaixa,
        border: Border.all(
          color: cores.contornoVariante.withValues(alpha: 0.55),
        ),
        borderRadius: BorderRadius.circular(Raios.medio),
        boxShadow: Sombras.nivel1,
      ),
      padding: const EdgeInsets.all(Espacos.cartao),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(atividade.titulo, style: tipografia.tituloMedio),
              ),
              const SizedBox(width: Espacos.sm),
              Etiqueta(
                texto: atividade.formato.rotulo,
                tom: TomDaEtiqueta.salvia,
              ),
            ],
          ),
          const SizedBox(height: Espacos.xs),
          Text(
            'Proposta por ${atividade.proponente.primeiroNome} · ${_formatoDaData.format(encerradaEm.toLocal())}',
            style: tipografia.corpoPequeno.copyWith(
              color: cores.sobreSuperficieVariante,
            ),
          ),
          if (atividade.descricao.isNotEmpty) ...[
            const SizedBox(height: Espacos.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(Espacos.md),
              decoration: BoxDecoration(
                color: cores.superficieContainer,
                borderRadius: BorderRadius.circular(Raios.padrao),
              ),
              child: Text(
                atividade.descricao,
                style: tipografia.corpoMedio.copyWith(
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
          const SizedBox(height: Espacos.md),
          if (competicao != null)
            Votacao(atividade: atividade, rodada: competicao!, eu: meuId),
          if (fotos.isNotEmpty)
            SizedBox(
              height: 154,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: fotos.length,
                separatorBuilder: (_, _) => const SizedBox(width: Espacos.sm),
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () => mostrarVisualizadorDeFotos(
                    context,
                    fotos: [for (final r in fotos) FotoParaVer.doRegistro(r)],
                    indiceInicial: i,
                    podeApagar: (foto) =>
                        meuId != null &&
                        foto.autor?.id == meuId &&
                        foto.id != null,
                    aoApagar: apagar == null
                        ? null
                        : (foto) => apagar!(foto.id!),
                    agora: agora,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(Raios.pequeno),
                    child: fotoDaApi(
                      fotos[i].miniaturaUrl,
                      width: fotos.length == 1
                          ? MediaQuery.sizeOf(context).width
                          : 184,
                      height: 154,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: fotos.length == 1
                            ? MediaQuery.sizeOf(context).width
                            : 184,
                        height: 154,
                        color: cores.superficieContainer,
                        alignment: Alignment.center,
                        child: Icon(
                          Symbols.image,
                          color: cores.sobreSuperficieVariante,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (fotos.isNotEmpty) const SizedBox(height: Espacos.sm),
          Text(
            switch (fotos.length) {
              0 => 'Sem fotos',
              1 => '1 foto',
              final n => '$n fotos',
            },
            style: tipografia.corpoPequeno.copyWith(
              color: cores.sobreSuperficieVariante,
            ),
          ),
          const SizedBox(height: Espacos.sm),
          FaixaDeReacoes(
            reacoes: item.reacoes,
            totalDeComentarios: item.totalDeComentarios,
            paleta: paleta,
            aoReagir: aoReagir,
            aoAbrirComentarios: aoAbrirComentarios,
          ),
        ],
      ),
    );
  }
}

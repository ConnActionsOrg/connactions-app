typedef PaginaFeedback = ({List<Relato> itens, int? proximo});

class Relato {
  const Relato({
    required this.tipo,
    required this.tela,
    required this.mensagem,
    required this.autor,
    required this.data,
  });
  final String tipo, tela, mensagem, autor;
  final DateTime data;
  factory Relato.deJson(Map<String, dynamic> j) => Relato(
    tipo: j['tipo'] as String,
    tela: j['tela'] as String,
    mensagem: j['mensagem'] as String,
    autor: j['autor'] as String,
    data: DateTime.parse(j['criado_em'] as String).toLocal(),
  );
}

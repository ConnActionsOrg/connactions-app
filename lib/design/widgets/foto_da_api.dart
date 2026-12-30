import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../app/config.dart';
import '../../app/dependencias.dart';
import '../../app/sessao.dart';

bool fotoInterna(String url, String api) {
  final origem = Uri.parse(api);
  final foto = Uri.tryParse(url);
  return foto != null &&
      foto.hasAuthority &&
      foto.userInfo.isEmpty &&
      foto.scheme == origem.scheme &&
      foto.host == origem.host &&
      foto.port == origem.port &&
      foto.path.startsWith('/midia/');
}

// Não repassa o token a avatares externos nem a destinos de redirecionamento.
final _foto = FutureProvider.autoDispose.family<Uint8List, String>((
  ref,
  url,
) async {
  final conta = await ref.watch(contaProvider.future);
  if (conta == null || !ref.mounted || !fotoInterna(url, Config.apiUrl)) {
    throw StateError('Foto sem sessão');
  }
  final token = await ref.read(autenticadorProvider).obterIdToken();
  if (token == null || !ref.mounted) throw StateError('Sem sessão');
  final cliente = http.Client();
  ref.onDispose(cliente.close);
  final pedido = http.Request('GET', Uri.parse(url))
    ..followRedirects = false
    ..headers['Authorization'] = 'Bearer $token';
  final resposta = await cliente
      .send(pedido)
      .timeout(const Duration(seconds: 30));
  if (resposta.statusCode != 200) throw StateError('Foto indisponível');
  return resposta.stream.toBytes().timeout(const Duration(seconds: 45));
}, retry: (_, _) => null);

Widget fotoDaApi(
  String url, {
  required BoxFit fit,
  required ImageErrorWidgetBuilder errorBuilder,
  double? width,
  double? height,
}) {
  if (!fotoInterna(url, Config.apiUrl)) {
    return Image.network(
      url,
      fit: fit,
      width: width,
      height: height,
      errorBuilder: errorBuilder,
    );
  }
  return Consumer(
    builder: (context, ref, _) => ref
        .watch(_foto(url))
        .when(
          skipLoadingOnReload: false,
          data: (bytes) => Image.memory(
            bytes,
            fit: fit,
            width: width,
            height: height,
            errorBuilder: errorBuilder,
          ),
          error: (erro, pilha) => errorBuilder(context, erro, pilha),
          loading: () => SizedBox(width: width, height: height),
        ),
  );
}

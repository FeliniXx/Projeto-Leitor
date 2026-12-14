// Visualização do app no navegador, dentro de uma moldura de celular.
//
//   dart tool/preview/servidor.dart   ->   http://localhost:8123
//
// Roda `lib/main_preview.dart` com `flutter run -d web-server` e, a cada
// arquivo salvo em lib/ ou assets/, recompila e recarrega a tela sozinho.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

const _porta = 8123;

String _fase = 'compilando';
int _versao = 0;
final _saida = StringBuffer();
bool _alteradoDuranteCompilacao = false;

Future<void> main() async {
  final raiz = File.fromUri(Platform.script).parent.parent.parent;
  final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, _porta);

  final reserva = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final portaFlutter = reserva.port;
  await reserva.close();

  final flutter = await Process.start(
    'flutter',
    [
      'run',
      '-d',
      'web-server',
      '-t',
      'lib/main_preview.dart',
      '--web-hostname=127.0.0.1',
      '--web-port=$portaFlutter',
    ],
    workingDirectory: raiz.path,
    runInShell: true,
  );

  void recompilar() {
    if (_fase == 'compilando') {
      _alteradoDuranteCompilacao = true;
      return;
    }
    _fase = 'compilando';
    _saida.clear();
    flutter.stdin.write('R');
    unawaited(flutter.stdin.flush());
  }

  void concluir(String fase) {
    _fase = fase;
    if (fase == 'pronto') _versao++;
    if (_alteradoDuranteCompilacao) {
      _alteradoDuranteCompilacao = false;
      recompilar();
    }
  }

  void lerLinha(String linha) {
    stdout.writeln(linha);
    _saida.writeln(linha);
    if (_fase != 'compilando') return;
    if (linha.contains('is being served at') ||
        linha.contains('Restarted application') ||
        linha.contains('Recompile complete')) {
      concluir('pronto');
    } else if (linha.contains('Failed to compile') ||
        linha.contains('Try again after fixing')) {
      concluir('erro');
    }
  }

  for (final fluxo in [flutter.stdout, flutter.stderr]) {
    fluxo
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(lerLinha);
  }

  Timer? espera;
  for (final pasta in ['lib', 'assets']) {
    Directory('${raiz.path}/$pasta').watch(recursive: true).listen((_) {
      espera?.cancel();
      espera = Timer(const Duration(milliseconds: 300), recompilar);
    });
  }

  ProcessSignal.sigint.watch().listen((_) => flutter.stdin.write('q'));
  unawaited(
    flutter.exitCode.then((codigo) {
      stdout.writeln('O Flutter encerrou (código $codigo).');
      exit(codigo);
    }),
  );

  stdout.writeln('Visualização em http://localhost:$_porta');
  final cliente = HttpClient()..autoUncompress = false;
  await for (final pedido in servidor) {
    unawaited(_atender(pedido, cliente, portaFlutter, raiz));
  }
}

Future<void> _atender(
  HttpRequest pedido,
  HttpClient cliente,
  int portaFlutter,
  Directory raiz,
) async {
  final resposta = pedido.response;
  try {
    resposta.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    switch (pedido.uri.path) {
      case '/':
        resposta.headers.contentType = ContentType.html;
        await resposta.addStream(
          File('${raiz.path}/tool/preview/celular.html').openRead(),
        );
      case '/estado':
        resposta.headers.contentType = ContentType.json;
        resposta.write(
          jsonEncode({
            'fase': _fase,
            'versao': _versao,
            'erro': _fase == 'erro' ? _saida.toString() : '',
          }),
        );
      default:
        await _repassar(pedido, cliente, portaFlutter);
    }
  } catch (erro) {
    try {
      resposta.statusCode = HttpStatus.badGateway;
    } on StateError {
      // A resposta já tinha começado.
    }
  } finally {
    await resposta.close().catchError((Object _) {});
  }
}

Future<void> _repassar(
  HttpRequest pedido,
  HttpClient cliente,
  int portaFlutter,
) async {
  final caminho = pedido.uri.path == '/app' ? '/' : pedido.uri.path;
  final repasse = await cliente.openUrl(
    pedido.method,
    Uri.http('127.0.0.1:$portaFlutter', caminho),
  );
  for (final nome in [HttpHeaders.rangeHeader, HttpHeaders.acceptHeader]) {
    final valor = pedido.headers.value(nome);
    if (valor != null) repasse.headers.set(nome, valor);
  }
  await repasse.addStream(pedido);
  final origem = await repasse.close();

  pedido.response.statusCode = origem.statusCode;
  origem.headers.forEach((nome, valores) {
    if (nome != HttpHeaders.transferEncodingHeader &&
        nome != HttpHeaders.cacheControlHeader &&
        nome != HttpHeaders.connectionHeader) {
      pedido.response.headers.set(nome, valores);
    }
  });
  await pedido.response.addStream(origem);
}

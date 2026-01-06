import 'dart:io';
import 'package:dart_project/server/controller.dart';

void main(List<String> args) async {
  if (args.length != 4 || args[2] != "--host") {
    print(
      'Usage: dart run server_main.dart <number of players> <timer> --host <port>',
    );
    return;
  }

  final int numPlayers = int.tryParse(args[0])!;
  if (numPlayers < 2 || numPlayers > 4) {
    print('The number of players must be between 2 to 4');
    return;
  }

  final int timer = int.tryParse(args[1])!;
  if (timer < 30 || timer > 600) {
    print('Timer must be between 30 and 600');
    return;
  }

  final int port = int.tryParse(args[3])!;

  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  print('Server is running on: ${server.address.address}:${server.port}');

  final controller = ServerController(
    numPlayers: numPlayers,
    timerSeconds: timer,
  );

  server.listen(controller.handleRequest);
}

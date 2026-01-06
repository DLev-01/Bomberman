import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:dart_project/client/view.dart';
import 'package:dart_project/client/view_controller.dart';
import 'package:dart_project/client/audio_helper.dart';
import 'package:flutter/material.dart';

void main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  if (args.length != 2) {
    throw ArgumentError(
      'Expected 2 arguments: <ip> <port>\n'
      'Example: 192.168.1.101 25000',
    );
  }

  final ip = args[0];
  final port = int.tryParse(args[1]);

  if (port == null) {
    throw ArgumentError('Port must be a valid integer');
  }

  final uri = Uri.parse('ws://$ip:$port');
  final channel = WebSocketChannel.connect(uri);

  final audioManager = AudioManager();
  await audioManager.init();

  final view = BombermanView();
  final controller = BomberController(view, channel, audioManager);
  controller.start();
}

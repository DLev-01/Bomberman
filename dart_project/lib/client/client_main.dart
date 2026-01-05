import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:dart_project/client/view.dart';
import 'package:dart_project/client/view_controller.dart';
import 'package:dart_project/client/audio_helper.dart';
import 'package:flutter/material.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final channel = WebSocketChannel.connect(Uri.parse('ws://localhost:15000'));

  final audioManager = AudioManager();
  await audioManager.init();

  final view = BombermanView();
  final controller = BomberController(view, channel, audioManager);
  controller.start();
}

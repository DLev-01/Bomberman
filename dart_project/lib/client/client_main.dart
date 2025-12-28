import 'package:web_socket_channel/web_socket_channel.dart';
import 'dart:convert';
import 'package:dart_project/client/view.dart';
import 'package:dart_project/client/controller.dart';
import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final channel = WebSocketChannel.connect(Uri.parse('ws://localhost:15000'));

  final view = BombermanView();
  final controller = BomberController(view, channel);
  controller.start();
}

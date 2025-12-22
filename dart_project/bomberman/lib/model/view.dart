import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import './block.dart';
import './bomb.dart';
import './controller.dart';
import '../common.dart';

class BomberView {
  final state = BomberState();

  void start(ViewObserver observer) {
    runApp(BomberApp(state, observer));
  }
}

class BomberApp extends StatefulWidget {
  final BomberState state;
  final ViewObserver observer;

  const BomberApp(this.state, this.observer, {super.key});

  @override
  State<BomberApp> createState() => _BomberAppState();
}

class _BomberAppState extends State<BomberApp> {
  late Timer timer;

  @override
  void initState() {
    super.initState();

    /// 1-second game loop
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      widget.observer.update(); // safe no-op after start
      widget.state.refresh();
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawKeyboardListener(
      focusNode: FocusNode()..requestFocus(),
      autofocus: true,
      onKey: (event) {
        if (event is! RawKeyDownEvent) return;

        switch (event.logicalKey.keyLabel) {
          case 'Arrow Up':
            widget.observer.onMove('up');
            break;
          case 'Arrow Down':
            widget.observer.onMove('down');
            break;
          case 'Arrow Left':
            widget.observer.onMove('left');
            break;
          case 'Arrow Right':
            widget.observer.onMove('right');
            break;
          case ' ':
            widget.observer.onPlace();
            break;
        }
        widget.state.refresh();
      },
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          appBar: AppBar(title: const Text("Bomberman")),
          body: AnimatedBuilder(
            animation: widget.state,
            builder: (context, _) {
              return Column(
                children: [
                  /// TIMER DISPLAY
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      _formatTime(widget.observer),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  /// GRID
                  Expanded(
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: gridCols,
                      ),
                      itemCount: gridRows * gridCols,
                      itemBuilder: (context, index) {
                        int row = index ~/ gridCols;
                        int col = index % gridCols;

                        final block =
                            widget.observer.getBlockAt(row, col);

                        final playerPos =
                            widget.observer.getPlayerGridPos();

                        /// PLAYER
                        if (playerPos[0] == row &&
                            playerPos[1] == col) {
                          return Container(color: Colors.blue);
                        }

                        /// BLOCK COLORS
                        Color color;
                        if (block is FloorBlock) {
                          color = Colors.white;
                        } else if (block is HardBlock) {
                          color = Colors.grey.shade800;
                        } else if (block is SoftBlock) {
                          color = Colors.brown;
                        } else if (block is Bomb) {
                          color = Colors.red;
                        } else if (block is Explosion) {
                          color = Colors.orange;
                        } else {
                          color = Colors.black;
                        }

                        return Container(
                          margin: const EdgeInsets.all(1),
                          color: color,
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Format mm:ss
  String _formatTime(ViewObserver observer) {
    final seconds = observer is BomberController
        ? observer.model.secondsLeft
        : 0;
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}

class BomberState extends ChangeNotifier {
  void refresh() => notifyListeners();
}

import 'package:flutter/material.dart';
import './block.dart';
import './bomb.dart';
import './controller.dart';
import '../common.dart';

class BomberView {
  final state = BomberState();

  /// Launch Flutter app with the given observer (controller)
  void start(ViewObserver observer) {
    runApp(BomberApp(state, observer));
  }
}

class BomberApp extends StatelessWidget {
  final BomberState state;
  final ViewObserver observer;

  const BomberApp(this.state, this.observer, {super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(title: const Text("Bomberman")),
        body: AnimatedBuilder(
          animation: state,
          builder: (context, _) {
            return Column(
              children: [
                Expanded(
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: gridCols,
                        ),
                    itemCount: gridRows * gridCols,
                    itemBuilder: (context, index) {
                      int row = index ~/ gridCols;
                      int col = index % gridCols;

                      Block block = observer.getBlockAt(row, col);

                      // Draw player
                      final playerPos = observer.getPlayerGridPos();
                      if (playerPos[0] == row && playerPos[1] == col) {
                        return Container(color: Colors.blue);
                      }

                      // Color based on block type
                      Color color;
                      if (block is FloorBlock)
                        color = Colors.white;
                      else if (block is HardBlock)
                        color = Colors.grey;
                      else if (block is SoftBlock)
                        color = Colors.brown;
                      else if (block is Bomb)
                        color = Colors.red;
                      else
                        color = Colors.black;

                      return Container(
                        margin: const EdgeInsets.all(1),
                        color: color,
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          observer.onMove('up');
                          state.refresh();
                        },
                        child: const Icon(Icons.arrow_upward),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          observer.onMove('down');
                          state.refresh();
                        },
                        child: const Icon(Icons.arrow_downward),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          observer.onMove('left');
                          state.refresh();
                        },
                        child: const Icon(Icons.arrow_back),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          observer.onMove('right');
                          state.refresh();
                        },
                        child: const Icon(Icons.arrow_forward),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          observer.onPlace();
                          state.refresh();
                        },
                        child: const Icon(Icons.brightness_1),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class BomberState extends ChangeNotifier {
  void refresh() => notifyListeners();
}

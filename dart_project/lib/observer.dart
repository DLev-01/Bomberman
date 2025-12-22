import 'package:dart_project/common.dart';

abstract interface class ViewObserver {
  // List<int> getPlayerGridPos();
  Block getBlockAt(int row, int col);
  // void onPlace();
  void start();
  void onMove(Dir direction);
  void onStop();
  void initGrid();
  // void update();
}

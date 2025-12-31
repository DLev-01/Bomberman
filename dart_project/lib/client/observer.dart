import 'package:dart_project/common_types.dart';

abstract interface class ViewObserver {
  void onPlace();
  void start();
  void onMove(Dir direction);
  void onStop();
  void initGrid();
}

import 'package:dart_project/common_types.dart';

abstract interface class ViewObserver {
  void onPlace();
  void start();
  void onMove(String inp);
  void initGrid();
}

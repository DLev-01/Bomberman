import './grid.dart';
import "../common.dart";

abstract class Player {
  late double x;
  late double y;
  double vx = 0.5;
  double vy = 0.5;
  bool alive = true;

  Player(this.x, this.y);

  bool canMove(double dx, double dy, Grid g) {
    return (dx>=0 && dx<=)
  }
  void move(String direction);
  void placeBomb();
}

class Player1 extends Player {
  Player1(double x, double y) : super(x, y);

  @override
  void placeBomb() {}

  @override
  void move(String direction) {}
}

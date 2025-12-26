import 'package:dart_project/common_types.dart';
import 'package:dart_project/observer.dart';
import 'package:flame/camera.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/experimental.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:dart_project/constants.dart';

double max(double a, double b) {
  return a > b ? a : b;
}

double min(double a, double b) {
  return a < b ? a : b;
}

class BombermanView {
  BomberGame? _game;
  late final List<ViewObserver> _observers = [];

  void addObserver(ViewObserver observer) {
    _observers.add(observer);
  }

  void start() {
    assert(_observers.isNotEmpty);
    _game = BomberGame(_observers.first);
    runApp(GameWidget(game: _game!, autofocus: true));
  }

  void updatePlayer(double x, double y, String img) {
    _game?.updatePlayer(x, y, img);
  }

  void addSoftBlock(int x, int y) async {
    Sprite softBlock = await Sprite.load("s_block.png");
    _game?.addObject(x, y, softBlock);
  }

  void addHardBlock(int x, int y) async {
    Sprite softBlock = await Sprite.load("hard_block.png");
    _game?.addObject(x, y, softBlock);
  }

  void addFloorBlock(int x, int y) async {
    Sprite softBlock = await Sprite.load("floor_block.png");
    _game?.addObject(x, y, softBlock);
  }

  void addBomb(int x, int y, {int index = 0}) async {
    Sprite bomb = await Sprite.load(animationFrames['bomb']![index]);
    _game?.addObject(x, y, bomb);
  }

  void drawExplosion(int x, int y, {int index = 0}) async {
    Sprite explosion = await Sprite.load(animationFrames['explosion']![index]);
    _game?.addObject(x, y, explosion);
  }
}

class BomberGame extends FlameGame with HasKeyboardHandlerComponents {
  final ViewObserver observer;

  BomberGame(this.observer) : super(world: MyWorld());

  void updatePlayer(double x, double y, String img) {
    (world as MyWorld).updatePlayer(x, y, img);
  }

  void addObject(int x, int y, Sprite sprite) {
    (world as MyWorld).addObject(x, y, sprite);
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    camera.viewport = FixedResolutionViewport(
      resolution: Vector2(gridCols * tileSize, gridRows * tileSize),
    );
    camera.viewfinder.anchor = Anchor.topLeft;
    camera.setBounds(
      Rectangle.fromLTWH(0, 0, gridCols * tileSize, gridRows * tileSize),
    );
  }
}

class MyWorld extends World with HasGameReference<BomberGame> {
  late Sprite floorSprite;
  late Sprite hardTileSprite;
  PlayerSprite user = PlayerSprite(position: Vector2.all(tileSize));

  @override
  Future<void> onLoad() async {
    game.observer.initGrid();
    add(user);
  }

  void addObject(int x, int y, Sprite sprite) {
    add(
      BlockSprite(
        position: Vector2(y * tileSize, x * tileSize),
        size: Vector2.all(tileSize),
        sprite: sprite,
      ),
    );
  }

  void updatePlayer(double x, double y, String img) {
    user.updateAttr(x, y, img);
  }
}

class BlockSprite extends SpriteComponent {
  BlockSprite({
    required Vector2 position,
    required Vector2 size,
    required Sprite sprite,
  }) : super(position: position, size: size, sprite: sprite);
}

class PlayerSprite extends SpriteComponent
    with KeyboardHandler, HasGameReference<BomberGame> {
  late final Map<String, Sprite> _sprites;
  final Set<LogicalKeyboardKey> _keysHeld = {};

  PlayerSprite({required Vector2 position})
    : super(position: position, size: Vector2.all(48), priority: 10);

  @override
  Future<void> onLoad() async {
    _sprites = {
      'p1_front1.png': await Sprite.load('p1_front1.png'),
      'p1_front2.png': await Sprite.load('p1_front2.png'),
      'p1_front.png': await Sprite.load('p1_front.png'),
      'p1_back1.png': await Sprite.load('p1_back1.png'),
      'p1_back2.png': await Sprite.load('p1_back2.png'),
      'p1_back.png': await Sprite.load('p1_back.png'),
      'p1_left1.png': await Sprite.load('p1_left1.png'),
      'p1_left2.png': await Sprite.load('p1_left2.png'),
      'p1_left.png': await Sprite.load('p1_left.png'),
      'p1_right1.png': await Sprite.load('p1_right1.png'),
      'p1_right2.png': await Sprite.load('p1_right2.png'),
      'p1_right.png': await Sprite.load('p1_right.png'),
    };

    sprite = _sprites['p1_front.png'];
  }

  void updateAttr(double x, double y, String img) {
    position = Vector2(y - 24, x - 32);
    sprite = _sprites[img];
  }

  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    if (event is KeyDownEvent) {
      _keysHeld.add(event.logicalKey);
    } else if (event is KeyUpEvent) {
      _keysHeld.remove(event.logicalKey);
    }
    return true;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_keysHeld.contains(LogicalKeyboardKey.keyW)) {
      game.observer.onMove(Dir.up);
    } else if (_keysHeld.contains(LogicalKeyboardKey.keyS)) {
      game.observer.onMove(Dir.down);
    } else if (_keysHeld.contains(LogicalKeyboardKey.keyA)) {
      game.observer.onMove(Dir.left);
    } else if (_keysHeld.contains(LogicalKeyboardKey.keyD)) {
      game.observer.onMove(Dir.right);
    } else {
      game.observer.onStop();
    }

    if (_keysHeld.contains(LogicalKeyboardKey.space)) {
      game.observer.onPlace();
    }
  }
}

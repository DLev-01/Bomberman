import 'package:dart_project/common_types.dart';
import 'package:dart_project/client/observer.dart';
import 'package:flame/camera.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/experimental.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:dart_project/constants.dart';

class BombermanView {
  BomberGame? _game;
  late final List<ViewObserver> _observers = [];
  final Map<String, Sprite> _sprites = {};

  void addObserver(ViewObserver observer) {
    _observers.add(observer);
  }

  void start() async {
    assert(_observers.isNotEmpty);
    _game = BomberGame(_observers.first);

    for (Map<String, List<String>> dir in playerAnimationFrames.values) {
      for (List<String> lst in dir.values) {
        for (String img in lst) {
          _sprites[img] = await Sprite.load(img);
        }
      }
    }

    for (List<String> lst in animationFrames.values) {
      for (String img in lst) {
        _sprites[img] = await Sprite.load(img);
      }
    }

    for (String img in staticBlocks) {
      _sprites[img] = await Sprite.load(img);
    }
    print("before runApp");

    runApp(GameWidget(game: _game!, autofocus: true));
  }

  void updatePlayer(double x, double y, String img) {
    _game?.updatePlayer(x, y, _sprites[img]!);
  }

  void removeObject(int x, int y) {
    _game?.removeObject(x, y);
  }

  void addSoftBlock(int x, int y) async {
    if (!_sprites.containsKey("s_block.png")) {
      print("NO S_BLOCK KEY!");
    }
    Sprite softBlock = _sprites["s_block.png"]!;
    _game?.addObject(x, y, softBlock);
  }

  void addHardBlock(int x, int y) async {
    Sprite hardBlock = _sprites["hard_block.png"]!;
    _game?.addStaticObject(x, y, hardBlock);
  }

  void addFloorBlock(int x, int y) async {
    Sprite floorBlock = _sprites["floor_block.png"]!;
    _game?.addStaticObject(x, y, floorBlock);
  }

  void addBomb(int x, int y, String img) async {
    _game?.addObject(x, y, _sprites['bomb1.png']!);
  }

  void addExplosion(int x, int y, String img) async {
    _game?.addObject(x, y, _sprites['explosion.png']!);
  }
}

class BomberGame extends FlameGame with HasKeyboardHandlerComponents {
  final ViewObserver observer;

  BomberGame(this.observer) : super(world: MyWorld());

  void updatePlayer(double x, double y, Sprite sprite) {
    (world as MyWorld).updatePlayer(x, y, sprite);
  }

  void addStaticObject(int x, int y, Sprite sprite) {
    (world as MyWorld).addStaticObject(x, y, sprite);
  }

  void addObject(int x, int y, Sprite sprite) {
    (world as MyWorld).addObject(x, y, sprite);
  }

  void removeObject(int x, int y) {
    (world as MyWorld).removeObject(x, y);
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
  PlayerSprite user = PlayerSprite(position: Vector2.all(tileSize));
  List<BlockSprite> blocks = [];

  @override
  Future<void> onLoad() async {
    game.observer.initGrid();
    add(user);
  }

  void addStaticObject(int x, int y, Sprite sprite) {
    add(
      StaticBlockSprite(
        position: Vector2(y * tileSize, x * tileSize),
        size: Vector2.all(tileSize),
        sprite: sprite,
      ),
    );
  }

  void addObject(int x, int y, Sprite sprite) {
    final obj = BlockSprite(
      position: Vector2(y * tileSize, x * tileSize),
      size: Vector2.all(tileSize),
      sprite: sprite,
    );
    blocks.add(obj);
    add(obj);
  }

  void removeObject(int x, int y) {
    List<BlockSprite> toRemove = [];
    for (final block in blocks) {
      if (block.position[0] ~/ tileSize == y &&
          block.position[1] ~/ tileSize == x) {
        remove(block);
        toRemove.add(block);
      }
    }

    for (final b in toRemove) {
      blocks.remove(b);
    }
  }

  void updatePlayer(double x, double y, Sprite sprite) {
    user.updateAttr(x, y, sprite);
  }
}

class StaticBlockSprite extends SpriteComponent {
  StaticBlockSprite({
    required Vector2 position,
    required Vector2 size,
    required Sprite sprite,
  }) : super(position: position, size: size, sprite: sprite);
}

class BlockSprite extends SpriteComponent {
  BlockSprite({
    required Vector2 position,
    required Vector2 size,
    required Sprite sprite,
  }) : super(position: position, size: size, sprite: sprite);

  @override
  void onRemove() {
    super.onRemove();
    removeFromParent();
  }
}

class PlayerSprite extends SpriteComponent
    with KeyboardHandler, HasGameReference<BomberGame> {
  final Set<LogicalKeyboardKey> _keysHeld = {};

  PlayerSprite({required Vector2 position})
    : super(position: position, size: Vector2.all(48), priority: 10);

  void updateAttr(double x, double y, Sprite nextSprite) {
    position = Vector2(y - 24, x - 32);
    sprite = nextSprite;
  }

  @override
  Future<void> onLoad() async {
    sprite = await Sprite.load('p1_front.png');
  }

  @override
  void onRemove() {
    super.onRemove();
    removeFromParent();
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

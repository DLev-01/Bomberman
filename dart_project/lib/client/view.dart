import 'dart:async';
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

  Future<void> start() async {
    assert(_observers.isNotEmpty);
    _game = BomberGame(observer: _observers.first, sprites: _sprites);
    runApp(GameWidget(game: _game!, autofocus: true));
    await _game!.done;
  }

  void updatePlayer(double x, double y, String img) {
    print("Updating Player...");
    _game?.updatePlayer(x, y, _sprites[img]!);
  }

  void updateObject(int x, int y, String img) {
    _game?.updateObject(x, y, _sprites[img]!);
  }

  void removeObject(int x, int y) {
    _game?.removeObject(x, y);
  }

  void addSoftBlock(int x, int y, String img) {
    print("Adding Soft Block...");
    Sprite softBlock = _sprites[img]!;
    _game?.addObject(x, y, softBlock, 1);
  }

  void addHardBlock(int x, int y) {
    print("Adding Hard Block...");
    Sprite hardBlock = _sprites["hard_block.png"]!;
    _game?.addStaticObject(x, y, hardBlock, 1);
  }

  void addFloorBlock(int x, int y) {
    print("Adding Floor Block...");
    Sprite floorBlock = _sprites["floor_block.png"]!;
    _game?.addStaticObject(x, y, floorBlock, 0);
  }

  void addBomb(int x, int y, String img) {
    print("Adding Bomb...");
    _game?.addObject(x, y, _sprites['bomb1.png']!, 1);
  }

  void addExplosion(int x, int y, String img) {
    print("Adding Explosion...");
    _game?.addObject(x, y, _sprites['explosion.png']!, 1);
  }
}

class BomberGame extends FlameGame with HasKeyboardHandlerComponents {
  final ViewObserver observer;
  final Map<String, Sprite> sprites;

  late final Completer<void> _readyCompleter;
  Future<void> get done => _readyCompleter.future;

  BomberGame({required this.observer, required this.sprites})
    : super(world: MyWorld()) {
    _readyCompleter = Completer<void>();
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    for (final img in assetImages) {
      sprites[img] = await Sprite.load(img);
    }

    camera.viewport = FixedResolutionViewport(
      resolution: Vector2(gridCols * tileSize, gridRows * tileSize),
    );

    camera.viewfinder.anchor = Anchor.topLeft;

    camera.setBounds(
      Rectangle.fromLTWH(0, 0, gridCols * tileSize, gridRows * tileSize),
    );

    _readyCompleter.complete();
  }

  void updatePlayer(double x, double y, Sprite s) =>
      (world as MyWorld).updatePlayer(x, y, s);

  void addStaticObject(int x, int y, Sprite s, int p) =>
      (world as MyWorld).addStaticObject(x, y, s, p);

  void addObject(int x, int y, Sprite s, int p) =>
      (world as MyWorld).addObject(x, y, s, p);

  void updateObject(int x, int y, Sprite s) =>
      (world as MyWorld).updateObject(x, y, s);

  void removeObject(int x, int y) => (world as MyWorld).removeObject(x, y);
}

class MyWorld extends World with HasGameReference<BomberGame> {
  PlayerSprite user = PlayerSprite(position: Vector2.all(tileSize));
  Map<String, BlockSprite> blocks = {};

  @override
  Future<void> onLoad() async {
    game.observer.initGrid();
    add(user);
  }

  void addStaticObject(int x, int y, Sprite s, int prio) {
    add(
      StaticBlockSprite(
        position: Vector2(y * tileSize, x * tileSize),
        size: Vector2.all(tileSize),
        sprite: s,
        prio: prio,
      ),
    );
  }

  void addObject(int x, int y, Sprite s, int prio) {
    final key = "$x,$y";

    if (blocks.containsKey(key)) {
      blocks[key]!.removeFromParent();
    }

    final obj = BlockSprite(
      position: Vector2(y * tileSize, x * tileSize),
      size: Vector2.all(tileSize),
      sprite: s,
      prio: prio,
    );

    blocks[key] = obj;
    add(obj);
  }

  void removeObject(int x, int y) {
    final key = "$x,$y";
    final component = blocks[key];
    if (component != null) {
      component.removeFromParent();
      blocks.remove(key);
      print(
        "Map entry removed for $key. Remaining children in World: ${children.length}",
      );
    } else {
      print("Warning: No object found at $key to remove");
    }
  }

  void updateObject(int x, int y, Sprite s) {
    blocks["$x,$y"]!.updateSprite(s);
  }

  void updatePlayer(double x, double y, Sprite s) {
    user.updateAttr(x, y, s);
  }
}

class StaticBlockSprite extends SpriteComponent {
  StaticBlockSprite({
    required Vector2 position,
    required Vector2 size,
    required Sprite sprite,
    required int prio,
  }) : super(position: position, size: size, sprite: sprite, priority: prio);

  void updateSprite(Sprite s) {
    sprite = s;
  }
}

class BlockSprite extends SpriteComponent {
  BlockSprite({
    required Vector2 position,
    required Vector2 size,
    required Sprite sprite,
    required int prio,
  }) : super(position: position, size: size, sprite: sprite, priority: prio);

  void updateSprite(Sprite s) {
    sprite = s;
  }
}

// 23 x 17
class PlayerSprite extends SpriteComponent
    with KeyboardHandler, HasGameReference<BomberGame> {
  final Set<LogicalKeyboardKey> _keysHeld = {};

  PlayerSprite({required Vector2 position})
    : super(position: position, size: Vector2.all(48), priority: 10);

  void updateAttr(double x, double y, Sprite nextSprite) {
    position = Vector2(y - 25, x - 32);
    sprite = nextSprite;
  }

  @override
  Future<void> onLoad() async {
    sprite = await Sprite.load('p1_front.png');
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

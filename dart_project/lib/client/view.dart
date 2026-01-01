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

  void addPlayer(int id, double initX, double initY, String dir) {
    String spriteImg = playerAnimationFrames[id]![dir]![0];
    _game?.addPlayer(id, initX, initY, _sprites[spriteImg]!);
  }

  void updatePlayerAtIndex(
    int i,
    double x,
    double y,
    String dir,
    bool changedDir,
    bool isMoving,
    bool isAlive,
  ) {
    print("Updating Player...");
    if (!isAlive) {
      _game?.removePlayer(i);
    } else {
      _game?.updatePlayer(i, x, y, dir, isMoving, changedDir);
    }
  }

  void updateObject(int x, int y, String obj, bool turnNextFrame) {
    _game?.updateObject(x, y, obj, turnNextFrame);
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

  void addPlayer(int id, double initX, double initY, Sprite s) =>
      (world as MyWorld).addPlayer(id, initX, initY, s);

  void updatePlayer(
    int i,
    double x,
    double y,
    String dir,
    bool isMoving,
    bool changedDir,
  ) => (world as MyWorld).updatePlayer(i, x, y, dir, isMoving, changedDir);

  void addStaticObject(int x, int y, Sprite s, int p) =>
      (world as MyWorld).addStaticObject(x, y, s, p);

  void addObject(int x, int y, Sprite s, int p) =>
      (world as MyWorld).addObject(x, y, s, p);

  void updateObject(int x, int y, String obj, bool turnNextFrame) =>
      (world as MyWorld).updateObject(x, y, obj, turnNextFrame);

  void removePlayer(int id) => (world as MyWorld).removePlayer(id);

  void removeObject(int x, int y) => (world as MyWorld).removeObject(x, y);
}

class MyWorld extends World with HasGameReference<BomberGame> {
  final Map<int, PlayerSprite> players = {};
  Map<String, BlockSprite> blocks = {};

  @override
  Future<void> onLoad() async {
    game.observer.initGrid();
  }

  void addPlayer(int id, double initX, double initY, Sprite s) {
    players[id] = PlayerSprite(position: Vector2(initY, initX));
    add(players[id]!);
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

  void removePlayer(int id) {
    final component = players[id];
    if (component != null) {
      component.removeFromParent();
      players.remove(id);
      print(
        "Removed player with ID $id. There are ${players.length} remaining.",
      );
    } else {
      print("No player with id $id");
    }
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
      print("No object at $key");
    }
  }

  void updateObject(int x, int y, String obj, bool turnNextFrame) {
    String key = "$x,$y";
    BlockSprite blockSprite = blocks[key]!;
    int oldFrame = blockSprite.frame;
    int numFrames = animationFrames[obj]!.length;

    if (turnNextFrame) {
      blockSprite.setFrame((oldFrame + 1) % numFrames);
      Sprite newSprite =
          game.sprites[animationFrames[obj]![blockSprite.frame]]!;
      blockSprite.updateSprite(newSprite);
    }
  }

  void updatePlayer(
    int i,
    double x,
    double y,
    String dir,
    bool isMoving,
    bool changedDir,
  ) {
    PlayerSprite player = players[i]!;
    int oldFrame = player.frame;
    int numFrames = playerAnimationFrames[i]![dir]!.length;

    if (!isMoving) {
      player.resetFrame();
      player.resetTicks();
      Sprite newSprite =
          game.sprites[playerAnimationFrames[i]![dir]![player.frame]]!;
      player.updateAttr(x, y, newSprite);
      return;
    }

    if (changedDir) {
      player.resetFrame();
      Sprite newSprite =
          game.sprites[playerAnimationFrames[i]![dir]![player.frame]]!;
      player.updateAttr(x, y, newSprite);
    } else {
      if (player.ticks == 10) {
        player.setFrame(
          (oldFrame + 1) % numFrames == 0 ? 1 : (oldFrame + 1) % numFrames,
        );
        player.resetTicks();
      }
      Sprite newSprite =
          game.sprites[playerAnimationFrames[i]![dir]![player.frame]]!;
      player.updateAttr(x, y, newSprite);
    }
    player.incrTicks();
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
  int _frame = 0;
  BlockSprite({
    required Vector2 position,
    required Vector2 size,
    required Sprite sprite,
    required int prio,
  }) : super(position: position, size: size, sprite: sprite, priority: prio);

  void updateSprite(Sprite s) {
    sprite = s;
  }

  void setFrame(int newFrame) => _frame = newFrame;
  int get frame => _frame;
}

// 23 x 17
class PlayerSprite extends SpriteComponent
    with KeyboardHandler, HasGameReference<BomberGame> {
  final Set<LogicalKeyboardKey> _keysHeld = {};
  int _frame = 0;
  int _ticks = 0;

  PlayerSprite({required Vector2 position})
    : super(position: position, size: Vector2.all(32), priority: 10);

  void updateAttr(double x, double y, Sprite nextSprite) {
    position = Vector2(y - 18, x - 18);
    sprite = nextSprite;
  }

  void setFrame(int newFrame) => _frame = newFrame;
  void resetFrame() => _frame = 0;
  void incrTicks() => _ticks++;
  void resetTicks() => _ticks = 0;

  int get frame => _frame;
  int get ticks => _ticks;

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

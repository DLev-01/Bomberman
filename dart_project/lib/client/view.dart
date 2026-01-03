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

  void addPlayer(int id, double initRow, double initCol, String dir) {
    String spriteImg = playerAnimationFrames[id]![dir]![0];
    _game?.addPlayer(id, initRow, initCol, _sprites[spriteImg]!);
  }

  void updatePlayerAtIndex(
    int id,
    double row,
    double col,
    String dir,
    bool changedDir,
    bool isMoving,
    bool isAlive,
  ) {
    // print("Updating Player...");
    if (!isAlive) {
      _game?.removePlayer(id);
    } else {
      _game?.updatePlayer(id, row, col, dir, isMoving, changedDir);
    }
  }

  void updateObject(int row, int col, String obj, bool turnNextFrame) {
    _game?.updateObject(row, col, obj, turnNextFrame);
  }

  void removeObject(int row, int col) {
    _game?.removeObject(row, col);
  }

  void addSoftBlock(int row, int col, String img) {
    // print("Adding Soft Block...");
    Sprite softBlock = _sprites[img]!;
    _game?.addObject(row, col, softBlock, 1, 'softblock');
  }

  void addHardBlock(int row, int col) {
    // print("Adding Hard Block...");
    Sprite hardBlock = _sprites["hard_block.png"]!;
    _game?.addStaticObject(row, col, hardBlock, 1);
  }

  void addFloorBlock(int row, int col) {
    // print("Adding Floor Block...");
    Sprite floorBlock = _sprites["floor_block.png"]!;
    _game?.addStaticObject(row, col, floorBlock, 0);
  }

  void addBomb(int row, int col, String img) {
    // print("Adding Bomb...");
    _game?.addObject(row, col, _sprites['bomb1.png']!, 1, 'bomb');
  }

  void addExplosion(int row, int col, String img) {
    // print("Adding Explosion...");
    _game?.addObject(row, col, _sprites['explosion.png']!, 1, 'explosion');
  }

  void removeAllExplosions() {
    _game?.removeAllExplosions();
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
      resolution: Vector2(
        (gridCols * tileSize).toDouble(),
        (gridRows * tileSize).toDouble(),
      ),
    );

    camera.viewfinder.anchor = Anchor.topLeft;

    camera.setBounds(
      Rectangle.fromLTWH(
        0,
        0,
        (gridCols * tileSize).toDouble(),
        (gridRows * tileSize).toDouble(),
      ),
    );

    _readyCompleter.complete();
  }

  void addPlayer(int id, double initrow, double initCol, Sprite s) =>
      (world as MyWorld).addPlayer(id, initrow, initCol, s);

  void updatePlayer(
    int id,
    double row,
    double col,
    String dir,
    bool isMoving,
    bool changedDir,
  ) => (world as MyWorld).updatePlayer(id, row, col, dir, isMoving, changedDir);

  void addStaticObject(int row, int col, Sprite s, int p) =>
      (world as MyWorld).addStaticObject(row, col, s, p);

  void addObject(int row, int col, Sprite s, int p, String name) =>
      (world as MyWorld).addObject(row, col, s, p, name);

  void updateObject(int row, int col, String obj, bool turnNextFrame) =>
      (world as MyWorld).updateObject(row, col, obj, turnNextFrame);

  void removePlayer(int id) => (world as MyWorld).removePlayer(id);

  void removeObject(int row, int col) =>
      (world as MyWorld).removeObject(row, col);

  void removeAllExplosions() => (world as MyWorld).removeAllExplosions();
}

class MyWorld extends World with HasGameReference<BomberGame> {
  final Map<int, PlayerSprite> players = {};
  Map<String, BlockSprite> blocks = {};

  @override
  Future<void> onLoad() async {
    game.observer.initGrid();
  }

  void addPlayer(int id, double initRow, double initCol, Sprite s) {
    players[id] = PlayerSprite(position: Vector2(initCol, initRow));
    add(players[id]!);
  }

  void addStaticObject(int row, int col, Sprite s, int prio) {
    add(
      StaticBlockSprite(
        position: Vector2(
          (col * tileSize).toDouble(),
          (row * tileSize).toDouble(),
        ),
        size: Vector2.all(tileSize.toDouble()),
        sprite: s,
        prio: prio,
      ),
    );
  }

  void addObject(int row, int col, Sprite s, int prio, String name) {
    final key = "$row,$col";

    if (blocks.containsKey(key)) {
      blocks[key]!.removeFromParent();
    }

    final obj = BlockSprite(
      position: Vector2(
        (col * tileSize).toDouble(),
        (row * tileSize).toDouble(),
      ),
      size: Vector2.all(tileSize.toDouble()),
      sprite: s,
      prio: prio,
      name: name,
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

  void removeObject(int row, int y) {
    final key = "$row,$y";
    final component = blocks[key];
    if (component != null) {
      component.removeFromParent();
      blocks.remove(key);
      print(
        "Map entry at $key is removed. Remaining children in World: ${children.length}",
      );
    } else {
      print("No object at $key");
    }
  }

  void removeAllExplosions() {
    for (String key in blocks.keys) {
      BlockSprite component = blocks[key]!;
      if (component.name == "explosion") {
        component.removeFromParent();
        blocks.remove(key);
      }
    }
  }

  void updateObject(int row, int col, String obj, bool turnNextFrame) {
    String key = "$row,$col";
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
    int id,
    double row,
    double col,
    String dir,
    bool isMoving,
    bool changedDir,
  ) {
    PlayerSprite player = players[id]!;
    int oldFrame = player.frame;
    int numFrames = playerAnimationFrames[id]![dir]!.length;

    if (!isMoving) {
      player.resetFrame();
      player.resetTicks();
      Sprite newSprite =
          game.sprites[playerAnimationFrames[id]![dir]![player.frame]]!;
      player.updateAttr(row, col, newSprite);
      return;
    }

    if (changedDir) {
      player.resetFrame();
      Sprite newSprite =
          game.sprites[playerAnimationFrames[id]![dir]![player.frame]]!;
      player.updateAttr(row, col, newSprite);
    } else {
      if (player.ticks == 10) {
        player.setFrame(
          (oldFrame + 1) % numFrames == 0 ? 1 : (oldFrame + 1) % numFrames,
        );
        player.resetTicks();
      }
      Sprite newSprite =
          game.sprites[playerAnimationFrames[id]![dir]![player.frame]]!;
      player.updateAttr(row, col, newSprite);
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
  String name;
  BlockSprite({
    required Vector2 position,
    required Vector2 size,
    required Sprite sprite,
    required int prio,
    required this.name,
  }) : super(
         position: position,
         size: size,
         sprite: sprite,
         priority: prio,
         anchor: Anchor.topLeft,
       );

  void updateSprite(Sprite s) {
    sprite = s;
  }

  void setFrame(int newFrame) => _frame = newFrame;
  int get frame => _frame;
}

class PlayerSprite extends SpriteComponent
    with KeyboardHandler, HasGameReference<BomberGame> {
  final Set<LogicalKeyboardKey> _keysHeld = {};
  int _frame = 0;
  int _ticks = 0;

  PlayerSprite({required Vector2 position})
    : super(
        position: position,
        size: Vector2.all(32),
        priority: 10,
        anchor: Anchor.center,
      );

  void updateAttr(double row, double col, Sprite nextSprite) {
    position = Vector2(col, row);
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

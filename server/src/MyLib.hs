{-# LANGUAGE DuplicateRecordFields #-}
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE NoFieldSelectors #-}

module MyLib (
  Vec2(..),
  Direction(..),
  Grid(..),
  GridObject(..),
  PowerUp(..),
  Bomb(..),
  Explosion(..),
  Bomberman(..),
  BombermanGame(..),
  makeBombermanGame,
  update,
  movePlayer,
  spawnBomb
) where

import Data.List (find)
--import Data.Maybe (catMaybes)
import System.Random (StdGen, mkStdGen, random)
import Control.Monad.State (State, state, evalState, get, modify)

type Id = Int
type Cell = (Int, Int)
type Tick = Int   -- time unit

data Vec2 = Vec2 { x :: !Int, y :: !Int }
  deriving (Show, Eq)

data Direction
  = North
  | West
  | East
  | South
  deriving (Show, Eq)

data Grid = Grid {
  rows :: !Int,
  cols :: !Int,
  objs :: ![[GridObject]]
} deriving (Show, Eq)

data GridObject
  = HardBlock
  | SoftBlock
  | Floor
  | PoweredFloor PowerUp
  deriving (Show, Eq)

data PowerUp
  = FireUp
  | BombUp
  | SpeedUp
  deriving (Show, Eq)

data Bomb = Bomb {
  owner :: !Id,   -- id of bomberman
  cell :: Cell,
  range :: Int,
  fuse :: Tick    -- remaining time before explosion
} deriving (Show, Eq)

data Explosion = Explosion {
  cell :: Cell,
  ogBomb :: Cell,   -- cell of triggering bomb
  duration :: Tick  -- remaining time
} deriving (Show, Eq)

data Bomberman = Bomberman {
  id :: !Id,
  isDefeated :: Bool,
  position :: Vec2,   -- anchored top-left of collision box
  speed :: Int,       -- per tick
  maxBombs :: Int,
  bombRange :: Int    -- bomb range in tiles
} deriving (Show, Eq)

data BombermanGame = BombermanGame {
  isGameDone :: Bool,
  cellSize :: Int,
  grid :: Grid,
  players :: [Bomberman],
  bombs :: [Bomb],
  explosions :: [Explosion],
  ticksPerSec :: Tick
} deriving (Show, Eq)

makeBombermanGame :: BombermanGame
makeBombermanGame = BombermanGame {
  isGameDone = False,
  cellSize = cellSize,
  grid = evalState (initGrid 13 15) (mkStdGen seed),
  players = [
    spawnPlayer 1 (1,1) 
  ],
  bombs = [],
  explosions = [],
  ticksPerSec = 8
} 
  where
    cellSize = 16
    softChance = 0.4
    seed = 67

    rand :: State StdGen Double
    rand = state random
    
    initGrid :: Int -> Int -> State StdGen Grid
    initGrid rows cols = do
      objs <- mapM initRow [1..rows]
      pure Grid {
      rows = rows,
      cols = cols,
      objs = objs  
    }
      where
        initRow r = mapM initCol [1..cols]
          where
            initCol c
              | r `elem` [1, rows] = pure HardBlock
              | c `elem` [1, cols] = pure HardBlock
              | odd r && odd c = pure HardBlock
              | otherwise = do
                x <- rand
                if x < softChance then
                  pure SoftBlock
                else
                  pure Floor
    
    spawnPlayer :: Id -> Cell -> Bomberman
    spawnPlayer bid (r, c) = Bomberman {
      id = bid,
      isDefeated = False,
      position = Vec2 {
        x = cellSize*c,
        y = cellSize*r
      },
      speed = 4,
      maxBombs = 1,
      bombRange = 1
    }

updateIf :: (a -> a) -> (a -> Bool) -> [a] -> [a]
updateIf transform cond ls = go ls
  where
    go [] = []
    go (x:xs)
      | cond x = transform x : go xs
      | otherwise = x : go xs

updateAt :: (a -> a) -> Int -> [a] -> [a]
updateAt transform idx ls = go 0 ls
  where
    go _ [] = []
    go i (x:xs)
      | idx == i = transform x : xs
      | otherwise = x : go (i+1) xs

-- update tick
update :: State BombermanGame ()
update = do
  game <- get
  mapM_ updateBomb game.bombs
  where
    updateBomb :: Bomb -> State BombermanGame ()
    updateBomb bomb = do
      game <- get
      let 
        bomb' = bomb {fuse = bomb.fuse - 1}
      if bomb'.fuse <= 0 then do
        explodeBomb bomb
        modify $ \game' -> game' {bombs = filter (/= bomb) game'.bombs}
      else do
        modify $ \game' -> game' {bombs = updateIf (\_ -> bomb') (== bomb) game.bombs}

-- GridObjects in collision with gridbox anchored at top left corner
getObjs :: BombermanGame -> Vec2 -> [GridObject]
getObjs game pos = [
  getObj pos, 
  getObj pos {x = pos.x + game.cellSize - 1},
  getObj pos {y = pos.y + game.cellSize - 1},
  getObj pos {x = pos.x + game.cellSize - 1, y = pos.y + game.cellSize - 1}
  ]
  where
    getObj :: Vec2 -> GridObject
    getObj pos' = (game.grid.objs !! (pos'.y `div` game.cellSize)) !! (pos'.x `div` game.cellSize)

collideCell :: Bomberman -> Cell -> State BombermanGame ()
collideCell player (r,c) = do
  game <- get
  case (game.grid.objs !! r) !! c of 
    PoweredFloor pup -> do
      let
        player' = case pup of
          FireUp -> player {bombRange = player.bombRange + 1}
          BombUp -> player {maxBombs = player.maxBombs + 1}
          SpeedUp -> player {speed = player.speed + 2}
      modify $ \game' -> game' {
        grid = game'.grid {objs = updateAt (updateAt (\_ -> Floor) c) r game'.grid.objs},
        players = updateIf (\_ -> player') (== player) game'.players
        }
    _ -> pure ()

movePlayer ::  Id -> Direction -> State BombermanGame ()
movePlayer bid dir = do
  game <- get
  case find (\b -> b.id == bid) game.players of
    Nothing -> pure ()
    Just player -> do
      let 
        oldPos = player.position
        newPos = case dir of
          North -> oldPos {y = oldPos.y - player.speed}
          West -> oldPos {x = oldPos.x - player.speed}
          East -> oldPos {x = oldPos.x + player.speed}
          South -> oldPos {y = oldPos.y + player.speed}

        cell x y = (y `div` game.cellSize, x `div` game.cellSize)

        cells :: Vec2 -> [Cell]
        cells pos = [
          cell (pos.x) (pos.y),
          cell (pos.x + game.cellSize - 1) (pos.y),
          cell (pos.x) (pos.y + game.cellSize - 1),
          cell (pos.x + game.cellSize - 1) (pos.y + game.cellSize - 1)
          ]

        player' = player {position = newPos}
                
        walkable obj = case obj of 
          Floor -> True
          PoweredFloor _ ->  True
          _ -> False

        collidedBombs :: Vec2 -> [Bomb]
        collidedBombs pos =  filter (\b -> b.cell `elem` (cells pos)) game.bombs
        
      if all walkable (getObjs game newPos) then do
        if length (collidedBombs newPos) == 0 || collidedBombs oldPos == collidedBombs newPos then do
          modify $ \game' -> game' {players = updateIf (\_ -> player') (== player) game'.players}
          mapM_ (collideCell player') (cells newPos)
        else do
          pure ()
      else do
        pure ()

spawnBomb :: Id -> State BombermanGame ()
spawnBomb bid = do
  game <- get
  case find (\b -> b.id == bid) game.players of
    Nothing -> pure ()
    Just bomber -> do
      let
        -- Get closest cell to center 
        r = (bomber.position.y + (game.cellSize `div` 2)) `div` game.cellSize
        c = (bomber.position.x + (game.cellSize `div` 2)) `div` game.cellSize

        bomb = Bomb {
          owner = bomber.id,
          cell = (r,c),
          range = bomber.bombRange,
          fuse = game.ticksPerSec
        }

      if length (filter (\b -> b.owner == bomber.id) game.bombs) < bomber.maxBombs && (game.grid.objs !! r) !! c == Floor then 
        modify $ \game' -> game' {bombs = game'.bombs <> [bomb]}
      else
        pure ()

explodeBomb :: Bomb -> State BombermanGame ()
explodeBomb bomb = do
  game <- get
  let
    (r,c) = bomb.cell
    drdc = [(-1,0),(1,0),(0,-1),(0,1)]

    explodable (rr, cc) =
      case (game.grid.objs !! rr) !! cc of
        HardBlock -> False
        _ -> True

    ray (dr, dc) = takeWhile explodable [(r+i*dr,c+i*dc) | i <- [1..bomb.range]]

    cells = (r,c) : concatMap ray drdc
  mapM_ explodeCell cells
  where
    explodeCell :: Cell -> State BombermanGame ()
    explodeCell (r,c) = do
      game <- get
      case (game.grid.objs !! r) !! c of
        HardBlock -> pure ()
        _ -> do
          let
            explosion = Explosion {
              cell = (r,c),
              ogBomb = bomb.cell,
              duration = game.ticksPerSec
            }
          modify $ \game' -> game' {
            grid = game'.grid {objs = updateAt (updateAt (\_ -> Floor) c) r game'.grid.objs},
            explosions = game'.explosions <> [explosion]
            }
      
      mapM_ goBombs game.bombs
      where
        goBombs b = do
          if b == bomb then do
            pure ()
          else if b.cell == (r,c) then do
            explodeBomb b
          else do
            pure ()

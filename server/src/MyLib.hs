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
  Bomberman(..),
  BombermanGame(..),
  makeBombermanGame,
  movePlayer,
  spawnBomb
) where

import Data.List (find)
import System.Random (StdGen, mkStdGen, random)
import Control.Monad.State (State, state, evalState, get, put)

type Id = Int
type Cell = (Int, Int)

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
  | BombedFloor Bomb
  | PoweredFloor PowerUp
  deriving (Show, Eq)

data PowerUp
  = FireUp
  | BombUp
  | SpeedUp
  deriving (Show, Eq)

data Bomb = Bomb {
  cell :: Cell,
  exploded :: Bool
} deriving (Show, Eq)

data Bomberman = Bomberman {
  id :: !Id,
  position :: Vec2,   -- anchored top-left of collision box
  speed :: Int,
  bombs :: [Bomb],
  maxBombs :: Int,
  range :: Int        -- bomb range in tiles
} deriving (Show, Eq)

data BombermanGame = BombermanGame {
  isGameDone :: Bool,
  cellSize :: Int,
  grid :: Grid,
  players :: [Bomberman]
} deriving (Show, Eq)

makeBombermanGame :: BombermanGame
makeBombermanGame = BombermanGame {
  isGameDone = False,
  cellSize = cellSize,
  grid = evalState (initGrid 13 15) (mkStdGen seed),
  players = [
    spawnPlayer 1 (1,1) 
  ]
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
      position = Vec2 {
        x = cellSize*c,
        y = cellSize*r
      },
      speed = 4,
      bombs = [],
      maxBombs = 1,
      range = 1
    }

updateIf :: (a -> a) -> (a -> Bool) -> [a] -> [a]
updateIf update cond ls = go ls
  where
    go [] = []
    go (x:xs)
      | cond x = update x : go xs
      | otherwise = x : go xs

updateAt :: (a -> a) -> Int -> [a] -> [a]
updateAt update idx ls = go 0 ls
  where
    go _ [] = []
    go i (x:xs)
      | idx == i = update x : xs
      | otherwise = x : go (i+1) xs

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
        updateBomber b = case pup of
          FireUp -> b {range = b.range + 1}
          BombUp -> b {maxBombs = b.maxBombs + 1}
          SpeedUp -> b {speed = b.speed + 2}
      put game {
        grid = game.grid {objs = updateAt (updateAt (\_ -> Floor) c) r game.grid.objs},
        players = updateIf updateBomber (\b -> b.id == player.id) game.players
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
        
        objsAtNew = getObjs game newPos
      
      if all (`elem` [Floor]) (getObjs game oldPos) then do
        if all (\obj -> case obj of 
          Floor -> True
          PoweredFloor _ -> True
          _ -> False
          ) objsAtNew then do
          let 
            cell x y = (y `div` game.cellSize, x `div` game.cellSize)
            cells = [
              cell (player.position.x) (player.position.y),
              cell (player.position.x + game.cellSize - 1) (player.position.y),
              cell (player.position.x) (player.position.y + game.cellSize - 1),
              cell (player.position.x + game.cellSize - 1) (player.position.y + game.cellSize - 1)
              ]
          mapM_ (collideCell player) cells
          put game {players = updateIf (\p -> p {position = newPos}) (\b -> b.id == bid) game.players}
        else
          pure ()
      else if all (\obj -> case obj of 
        Floor -> True
        PoweredFloor _ -> True
        BombedFloor bomb -> bomb `elem` player.bombs  -- allow movement after bomb placement
        _ -> False
        ) objsAtNew then do
        put game {players = updateIf (\p -> p {position = newPos}) (\b -> b.id == bid) game.players}
      else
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
          cell = (r, c),
          exploded = False
        }

        grid' = game.grid {objs = updateAt (updateAt (\_ -> BombedFloor bomb) c) r game.grid.objs}
        players' = updateIf (\p -> p {bombs = p.bombs <> [bomb]}) (\b -> b.id == bid) game.players
      if length bomber.bombs < bomber.maxBombs && (game.grid.objs !! r) !! c == Floor then 
        put game {grid = grid', players = players'}
      else
        pure ()

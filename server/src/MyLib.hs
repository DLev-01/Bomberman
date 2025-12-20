{-# LANGUAGE DuplicateRecordFields #-}
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE NoFieldSelectors #-}
{-# LANGUAGE DeriveGeneric #-}

module MyLib (
  Direction(..),
  Bomberman(..),
  Grid(..),
  GridObject(..),
  BombermanGame(..),
  Vec2(..),
  Bomb(..),
  makeBombermanGame,
  movePlayer
) where

import GHC.Generics (Generic)
import Data.Aeson (ToJSON, FromJSON)

type Cell = (Int, Int)

data Vec2 = Vec2 { x :: !Int, y :: !Int }
  deriving (Show, Eq, Generic)

data Direction
  = North
  | West
  | East
  | South
  deriving (Show, Eq, Generic)

data Grid = Grid {
  rows :: Int,
  cols :: Int,
  objs :: [[GridObject]]
} deriving (Show, Eq, Generic)

data GridObject
  = HardBlock
  | SoftBlock
  | Floor
  | BombedFloor
  deriving (Show, Eq, Generic)

data Bomb = Bomb {
  cell :: Cell,
  exploded :: Bool  
} deriving (Show, Eq, Generic)

data Bomberman = Bomberman {
  position :: Vec2,   -- anchored top-left of collision box
  bomb :: Maybe Bomb
} deriving (Show, Eq, Generic)

data BombermanGame = BombermanGame {
  isGameDone :: Bool,
  cellSize :: Int,
  grid :: Grid,
  player :: Bomberman
} deriving (Show, Eq, Generic)

makeBombermanGame :: BombermanGame
makeBombermanGame = BombermanGame {
  isGameDone = False,
  cellSize = cellSize,
  grid = initGrid 13 15,
  player = spawnPlayer (1,1)
} 
  where
    cellSize = 16
    
    initGrid :: Int -> Int -> Grid
    initGrid rows cols = Grid {
      rows = rows,
      cols = cols,
      objs = initRows rows
    }
      where
        initRows 0 = []
        initRows 1 = [replicate cols HardBlock]
        initRows r
          | r == rows = initRows (r-1) <> [replicate cols HardBlock]
          | even r = initRows (r-1) <> [[HardBlock] <> replicate (cols-2) Floor <> [HardBlock]]
          | otherwise = initRows (r-1) <> [initCols cols]
          where
            initCols 0 = []
            initCols c
              | even c = initCols (c-1) <>  [Floor]
              | otherwise = initCols (c-1) <> [HardBlock]
    
    spawnPlayer :: Cell -> Bomberman
    spawnPlayer (r, c) = Bomberman {
      position = Vec2 {
        x = cellSize*c,
        y = cellSize*r
      },
      bomb = Nothing
    }

movePlayer :: BombermanGame -> Direction -> BombermanGame
movePlayer game dir = game { player = game.player { position = newPos' } }
  where 
    oldPos = game.player.position

    newPos = case dir of
      North -> oldPos { y = oldPos.y - 1}
      West -> oldPos { x = oldPos.x - 1}
      East -> oldPos { x = oldPos.x + 1}
      South -> oldPos { y = oldPos.y + 1}

    getObj :: Vec2 -> GridObject
    getObj pos = (game.grid.objs !! (pos.y `div` game.cellSize)) !! (pos.x `div` game.cellSize)

    newPos' = case getObj newPos of
      Floor -> case getObj newPos {x = newPos.x + game.cellSize - 1, y = newPos.y + game.cellSize - 1} of
        Floor -> newPos
        _ -> oldPos
      _ -> oldPos    

instance ToJSON Direction
instance FromJSON Direction

instance ToJSON GridObject
instance FromJSON GridObject

instance ToJSON Grid
instance FromJSON Grid

instance ToJSON Bomb
instance FromJSON Bomb

instance ToJSON Vec2
instance FromJSON Vec2

instance ToJSON Bomberman
instance FromJSON Bomberman

instance ToJSON BombermanGame
instance FromJSON BombermanGame
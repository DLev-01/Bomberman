{-# LANGUAGE DuplicateRecordFields #-}
{-# LANGUAGE DeriveAnyClass #-}
{-# LANGUAGE DeriveGeneric #-}
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE NoFieldSelectors #-}

module Common (
  Id,
  Cell,
  Tick,
  Vec2(..),
  Direction(..),
  Grid(..),
  GridObject(..),
  PlayerState(..),
  PowerUp(..),
  Bomb(..),
  Explosion(..),
  Bomberman(..),
  BombermanGame(..),
  ViewData(..),
  ClientAction(..),
  makeEmptyBombermanGame,
  encodeViewData,
  decodeViewData,
  clientAction2Txt,
  txt2ClientAction,
) where

import Data.Text (Text)
import Data.Aeson
import GHC.Generics (Generic)
import System.Random (StdGen, mkStdGen)
import qualified Data.ByteString.Lazy as BL

type Id = Int
type Cell = (Int, Int)
type Tick = Int   -- time unit

data Vec2 = Vec2 { x :: !Int, y :: !Int }
  deriving (Show, Eq, Generic)

data Direction
  = North
  | West
  | East
  | South
  deriving (Show, Eq, Generic)

data Grid = Grid {
  rows :: !Int,
  cols :: !Int,
  objs :: ![[GridObject]]
} deriving (Show, Eq, Generic)

data GridObject
  = HardBlock
  | SoftBlock
  | Floor
  | PoweredFloor PowerUp
  deriving (Show, Eq, Generic)

data PlayerState
  = Idle
  | Moving
  | Defeated
  deriving (Show, Eq, Generic)

data PowerUp
  = FireUp
  | BombUp
  | SpeedUp
  deriving (Show, Eq, Generic, Enum, Bounded)

data Bomb = Bomb {
  owner :: !Id,   -- id of bomberman
  cell :: Cell,
  range :: Int,
  fuse :: Tick    -- remaining time before explosion
} deriving (Show, Eq, Generic)

data Explosion = Explosion {
  cell :: Cell,
  ogBomb :: Cell,   -- cell of triggering bomb
  duration :: Tick  -- remaining time
} deriving (Show, Eq, Generic)

data Bomberman = Bomberman {
  id :: !Id,
  state :: PlayerState,
  facing :: Direction,
  position :: Vec2,   -- anchored top-left of collision box
  targetPos :: Vec2,
  speed :: Int,       -- per tick
  maxBombs :: Int,
  bombRange :: Int    -- bomb range in tiles
} deriving (Show, Eq, Generic)

data BombermanGame = BombermanGame {
  isGameDone :: Bool,
  cellSize :: Int,
  grid :: Grid,
  players :: [Bomberman],
  bombs :: [Bomb],
  explosions :: [Explosion],
  ticksPerSec :: Tick,
  timer :: Tick,
  rng :: StdGen
} deriving (Show, Eq)

instance ToJSON Vec2
instance ToJSON Direction
instance ToJSON Grid
instance ToJSON GridObject
instance ToJSON PlayerState
instance ToJSON PowerUp
instance ToJSON Bomb
instance ToJSON Explosion
instance ToJSON Bomberman
instance ToJSON BombermanGame where
  toJSON game = object 
    [ "isGameDone" .= game.isGameDone
    , "cellSize" .= game.cellSize
    , "grid" .= game.grid
    , "players" .= game.players
    , "bombs" .= game.bombs
    , "explosions" .= game.explosions
    , "ticksPerSec" .= game.ticksPerSec
    , "timer" .= game.timer
    ] -- excludes rng

instance FromJSON Vec2
instance FromJSON Direction
instance FromJSON Grid
instance FromJSON GridObject
instance FromJSON PlayerState
instance FromJSON PowerUp
instance FromJSON Bomb
instance FromJSON Explosion
instance FromJSON Bomberman
instance FromJSON BombermanGame where
  parseJSON = withObject "BombermanGame" $ \v -> do
    isGameDone  <- v .: "isGameDone"
    cellSize    <- v .: "cellSize"
    grid        <- v .: "grid"
    players     <- v .: "players"
    bombs       <- v .: "bombs"
    explosions  <- v .: "explosions"
    ticksPerSec <- v .: "ticksPerSec"
    timer       <- v .: "timer"
    let rng = makeEmptyBombermanGame.rng 
    return BombermanGame
      { isGameDone = isGameDone
      , cellSize = cellSize
      , grid = grid
      , players = players
      , bombs = bombs
      , explosions = explosions
      , ticksPerSec = ticksPerSec
      , timer = timer
      , rng = rng
      }

makeEmptyBombermanGame :: BombermanGame
makeEmptyBombermanGame = BombermanGame
  { isGameDone = False
  , cellSize = 0
  , grid = Grid
    { rows = 0
    , cols = 0
    , objs = []
    }
  , players = []
  , bombs = []
  , explosions = []
  , ticksPerSec = 0
  , timer = 0
  , rng = mkStdGen 0
  }

data ViewData = ViewData
  { playerID :: Id
  , gameState :: BombermanGame
  } deriving (Show, Eq)

instance ToJSON ViewData where
  toJSON viewData = object
    [ "pid" .= viewData.playerID
    , "game" .= viewData.gameState
    ]

instance FromJSON ViewData where
  parseJSON = withObject "ViewData" $ \v -> do
    playerID <- v .: "pid"
    gameState <- v .: "game"
    return ViewData
      { playerID = playerID
      , gameState = gameState
      }

encodeViewData :: ViewData -> BL.ByteString
encodeViewData viewData = encode viewData

decodeViewData :: BL.ByteString -> Maybe ViewData
decodeViewData = decode

data ClientAction
  = GoUp
  | GoDown
  | GoLeft
  | GoRight
  | FireBomb
  deriving (Show, Eq)

clientAction2Txt :: ClientAction -> Text
clientAction2Txt GoUp = "W"
clientAction2Txt GoDown = "S"
clientAction2Txt GoLeft = "A"
clientAction2Txt GoRight = "D"
clientAction2Txt FireBomb = "BOMB"

txt2ClientAction :: Text -> Maybe ClientAction
txt2ClientAction "W" = Just GoUp
txt2ClientAction "S" = Just GoDown
txt2ClientAction "A" = Just GoLeft
txt2ClientAction "D" = Just GoRight
txt2ClientAction "BOMB" = Just FireBomb
txt2ClientAction _ = Nothing

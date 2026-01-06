{-# LANGUAGE DuplicateRecordFields #-}
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE NoFieldSelectors #-}

module Bomberman (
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
  makeBombermanGame,
  spawnPlayer,
  update,
  movePlayer,
  spawnBomb
) where

import Data.List (find)
import Data.Text (Text)
import qualified Data.Text as T
import Data.Aeson
import GHC.Generics (Generic)
import System.Random (StdGen, mkStdGen, random)
import Control.Monad (when)
import Control.Monad.State (State, state, evalState, get, gets, modify)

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
  resultMessage :: Text,
  endGameTimer :: Maybe Tick,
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
    , "resultMessage" .= game.resultMessage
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
    resultMessage <- v .:? "resultMessage" .!= ""
    cellSize    <- v .: "cellSize"
    grid        <- v .: "grid"
    players     <- v .: "players"
    bombs       <- v .: "bombs"
    explosions  <- v .: "explosions"
    ticksPerSec <- v .: "ticksPerSec"
    timer       <- v .: "timer"
    let rng = mkStdGen 0 
    return BombermanGame
      { isGameDone = isGameDone
      , resultMessage = resultMessage
      , endGameTimer = Nothing
      , cellSize = cellSize
      , grid = grid
      , players = players
      , bombs = bombs
      , explosions = explosions
      , ticksPerSec = ticksPerSec
      , timer = timer
      , rng = rng
      }

makeBombermanGame :: BombermanGame
makeBombermanGame = BombermanGame {
  isGameDone = False,
  resultMessage = "",
  endGameTimer = Nothing,
  cellSize = cellSize,
  grid = initGrid nROWS nCOLS,
  players = [],
  bombs = [],
  explosions = [],
  ticksPerSec = ticksPerSec,
  timer = ticksPerSec * 60 * 3,
  rng = rng
} 
  where
    nROWS = 13
    nCOLS = 15
    cellSize = 32
    softChance = 0.4
    seed = 67
    ticksPerSec = 40

    rng = mkStdGen seed

    playerCells = [(1,1),(1,nCOLS-2),(nROWS-2,1),(nROWS-2,nCOLS-2)]
    
    initGrid :: Int -> Int -> Grid
    initGrid rows cols =
      Grid {
        rows = rows,
        cols = cols,
        objs = objs   
      }
      where
        objs = evalState (mapM initRow [1..rows]) rng

        initRow r = mapM initCol [1..cols]
          where
            randDouble :: State StdGen Double
            randDouble = state random

            initCol c
              | r `elem` [1, rows] = pure HardBlock
              | c `elem` [1, cols] = pure HardBlock
              | odd r && odd c = pure HardBlock
              | otherwise = do
                x <- randDouble
                if x < softChance && not ((r-1,c-1) `elem` playerCells) then do
                  pure SoftBlock
                else do
                  pure Floor
    
spawnPlayer :: Id -> State BombermanGame ()
spawnPlayer bid = do
  game <- get
  when (length game.players < 4) $ do
    spawnOn $ [
      (1,1),
      (1,game.grid.cols-2),
      (game.grid.rows-2,1),
      (game.grid.rows-2,game.grid.cols-2)
      ] !! length game.players
  where
    spawnOn :: (Int, Int) -> State BombermanGame ()
    spawnOn (r,c) = do
      cellSize <- gets (.cellSize)
      let
        player = Bomberman {
          id = bid,
          state = Idle,
          facing = South,
          position = Vec2 {
            x = cellSize*c,
            y = cellSize*r
          },
          targetPos = Vec2 {
            x = -1,
            y = -1
          },
          speed = 8,
          maxBombs = 2,
          bombRange = 1
          }
      modify $ \game -> game {players = game.players <> [player]}

rand :: State BombermanGame Double
rand = do
  rng <- gets (.rng)
  let
    (f, rng') = random rng
  modify $ \game -> game {rng = rng'}
  pure f

updateIf :: (a -> a) -> (a -> Bool) -> [a] -> [a]
updateIf transform cond ls = go ls
  where
    go [] = []
    go (x:xs)
      | cond x = transform x : go xs
      | otherwise = x : go xs

updateAt :: (a -> a) -> Int -> [a] -> [a]
updateAt transform = go
  where
    go _ [] = []
    go idx (x:xs)
      | idx == 0 = transform x : xs
      | otherwise = x : go (idx-1) xs

setCell :: Cell -> GridObject -> State BombermanGame ()
setCell (r,c) obj = 
  modify $ \game -> game {grid = game.grid {objs = updateAt (updateAt (\_ -> obj) c) r game.grid.objs}}

-- Cells in collision with bomberman hitbox
collidedCells :: Bomberman -> State BombermanGame [Cell]
collidedCells player = do
  game <- get
  let
    cell x y = (y `div` game.cellSize, x `div` game.cellSize)

    cells :: Vec2 -> [Cell]
    cells pos = [
      cell (pos.x) (pos.y),
      cell (pos.x + game.cellSize - 1) (pos.y),
      cell (pos.x) (pos.y + game.cellSize - 1),
      cell (pos.x + game.cellSize - 1) (pos.y + game.cellSize - 1)
      ]
  pure (cells player.position)

-- update tick
update :: State BombermanGame ()
update = do
  game <- get

  -- results logic
  let 
    alivePlayers = filter (\p -> p.state /= Defeated) game.players
    aliveCount = length alivePlayers

  if game.isGameDone then
    pure ()
  else if game.timer <= 0 then
    -- time ran out
    modify $ \g -> g { isGameDone = True, resultMessage = "Draw" }
  else
    case aliveCount of
      0 -> 
        -- all players died
        modify $ \g -> g { isGameDone = True, resultMessage = "Draw" }
      
      1 -> do
        case game.endGameTimer of
          Nothing -> 
            -- start 1 second delay
            modify $ \g -> g { endGameTimer = Just g.ticksPerSec }
          Just t -> 
            if t <= 0 then
              let winner = head alivePlayers 
              in modify $ \g -> g { isGameDone = True, resultMessage = "P" <> (T.pack $ show winner.id) <> " win" }
            else
              modify $ \g -> g { endGameTimer = Just (t - 1) }
        
        runPhysics
        
      _ -> do 
        modify $ \g -> g { endGameTimer = Nothing }
        runPhysics

  where
    runPhysics :: State BombermanGame ()
    runPhysics = do
      _ <- rand 
      modify $ \g -> g { timer = g.timer - 1 }

      mapM_ updateBomb =<< gets (.bombs)
      mapM_ updateExplosion =<< gets (.explosions)
      mapM_ updatePlayer =<< gets (.players)

    updateBomb :: Bomb -> State BombermanGame ()
    updateBomb bomb = do
      let 
        bomb' = bomb {fuse = bomb.fuse - 1}
      if bomb'.fuse <= 0 then do
        explodeBomb bomb
      else do
        modify $ \game -> game {bombs = updateIf (\_ -> bomb') (== bomb) game.bombs}
    
    updateExplosion :: Explosion -> State BombermanGame ()
    updateExplosion explosion = do
      let 
        explosion' = explosion {duration = explosion.duration - 1}
      if explosion'.duration <= 0 then do
        modify $ \game -> game {explosions = filter (/= explosion) game.explosions}
      else do
        modify $ \game -> game {explosions = updateIf (\_ -> explosion') (== explosion) game.explosions}

    updatePlayer :: Bomberman -> State BombermanGame ()
    updatePlayer player = do
      when (player.state == Moving) $ do
        if player.position == player.targetPos then do
          modify $ \game -> game {players = updateIf (\p -> p {state = Idle}) (\p -> p.id == player.id) game.players}
        else do
          modify $ \game -> game {players = updateIf (\p -> p {position = p.targetPos}) (\p -> p.id == player.id) game.players}
          cells <- collidedCells player {position = player.targetPos}
          mapM_ collideCell cells
      where
        collideCell :: Cell -> State BombermanGame ()
        collideCell (r,c) = do
          game <- get
          case (game.grid.objs !! r) !! c of 
            PoweredFloor pup -> do
              let
                powerUp p = case pup of
                  FireUp -> p {bombRange = p.bombRange + 1}
                  BombUp -> p {maxBombs = p.maxBombs + 1}
                  SpeedUp -> p {speed = p.speed + 4}

              setCell (r,c) Floor          
              modify $ \game' -> game' {
                players = updateIf powerUp (\p -> p.id == player.id) game'.players
                }
            _ -> pure ()

          explosions <- gets (.explosions)
          when ((r,c) `elem` [e.cell | e <- explosions]) $ do
            modify $ \game' -> game' {players = updateIf (\p -> p {state = Defeated}) (\p -> p.id == player.id) game'.players}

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

movePlayer ::  Id -> Direction -> State BombermanGame ()
movePlayer bid dir = do
  game <- get
  case find (\b -> b.id == bid) game.players of
    Nothing -> pure ()
    Just player -> do
      when (player.state /= Defeated) $ do
        let 
          (dx, dy) = case dir of
            North -> (0, -1)
            West -> (-1, 0)
            East -> (1, 0)
            South -> (0, 1)

          oldPos = player.position

          cell x y = (y `div` game.cellSize, x `div` game.cellSize)

          cells :: Vec2 -> [Cell]
          cells pos = [
            cell (pos.x) (pos.y),
            cell (pos.x + game.cellSize - 1) (pos.y),
            cell (pos.x) (pos.y + game.cellSize - 1),
            cell (pos.x + game.cellSize - 1) (pos.y + game.cellSize - 1)
            ]
                  
          walkable obj = case obj of 
            Floor -> True
            PoweredFloor _ ->  True
            _ -> False

          collidedBombs :: Vec2 -> [Bomb]
          collidedBombs pos =  filter (\b -> b.cell `elem` (cells pos)) game.bombs

          treadable pos =
            all walkable (getObjs game pos)
            && (all (`elem` (collidedBombs oldPos)) (collidedBombs pos))
          
          treadPos pos = takeWhile treadable [pos{x = pos.x+i*dx, y = pos.y+i*dy} | i <- [1..player.speed]]

        -- Change facing regardless        
        modify $ \game' -> game' {players = updateIf (\p -> p {facing = dir}) (\p -> p.id == player.id) game'.players}
    
        case reverse (treadPos oldPos) of
          [] -> pure ()
          (newPos:_) -> do
            let 
              updateP p = p {
                state = Moving,
                targetPos = newPos
              }
            modify $ \game' -> game' {players = updateIf updateP (\p -> p.id == player.id) game'.players}
          
spawnBomb :: Id -> State BombermanGame ()
spawnBomb bid = do
  game <- get
  case find (\b -> b.id == bid) game.players of
    Nothing -> pure ()
    Just bomber -> do
      when (bomber.state /= Defeated) $ do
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

        bombs <- gets (.bombs)
        when (length (filter (\b -> b.owner == bomber.id) bombs) < bomber.maxBombs && (game.grid.objs !! r) !! c == Floor && not (any (\b -> b.cell == (r,c)) bombs)) $ do
          modify $ \game' -> game' {bombs = game'.bombs <> [bomb]}

explodeBomb :: Bomb -> State BombermanGame ()
explodeBomb bomb = do
  game <- get
  let
    (r,c) = bomb.cell
    drdc = [(-1,0),(1,0),(0,-1),(0,1)]

    takeUntil :: [Cell] -> [Cell]
    takeUntil [] = []
    takeUntil ((rr,cc):rcs) =
      case (game.grid.objs !! rr) !! cc of
        HardBlock -> []
        SoftBlock -> [(rr,cc)]
        _ -> (rr,cc) : takeUntil rcs

    ray (dr, dc) = takeUntil [(r+i*dr,c+i*dc) | i <- [1..bomb.range]]

    cells = (r,c) : concatMap ray drdc
  
  -- Remove bomb first before exploding
  modify $ \game' -> game' {bombs = filter (/= bomb) game'.bombs}
  explodeCells bomb cells

-- avoids recomputation of cells
explodeCells :: Bomb -> [Cell] -> State BombermanGame ()
explodeCells bomb cells = do
  mapM_ explodeCell cells
  where
    explodeCell :: Cell -> State BombermanGame ()
    explodeCell (r,c) = do
      game <- get
      let
        explosion = Explosion {
          cell = (r,c),
          ogBomb = bomb.cell,
          duration = game.ticksPerSec
        }

        pupChance = 1

      case (game.grid.objs !! r) !! c of
        HardBlock -> pure ()
        SoftBlock -> do
          x <- rand

          if x < pupChance then do
            y <- rand
            let
              nPups = fromIntegral $ fromEnum (maxBound :: PowerUp) + 1

              spawnPup pup = do
                let
                  i = fromIntegral $ fromEnum pup
                when (i/nPups <= y && y < (i+1)/nPups) $ do
                  setCell (r,c) (PoweredFloor pup)
            mapM_ spawnPup [minBound .. maxBound]
          else do
            setCell (r,c) Floor

          modify $ \game' -> game' {
            explosions = game'.explosions <> [explosion]
            }

        _ -> do
          setCell (r,c) Floor
          modify $ \game' -> game' {
            explosions = game'.explosions <> [explosion]
            }

      -- Defeat players in cell
      players <- gets (.players)
      (flip mapM_) players $ \player -> do
        ccells <- collidedCells player
        when ((r,c) `elem` ccells) $ do
          modify $ \game' -> game' {players = updateIf (\p -> p {state = Defeated}) (\p -> p.id == player.id) game'.players}
      
      -- Chain bombs (exploding bomb should have been removed first)
      mapM_ explodeBomb =<< gets (filter (\b -> b.cell == (r,c) && b /= bomb) . (.bombs))

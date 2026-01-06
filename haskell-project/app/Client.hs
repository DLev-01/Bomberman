{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE NoFieldSelectors #-}
{-# LANGUAGE DuplicateRecordFields #-}

module Client where

import Common
import Data.List (find)
import Control.Monad (when, forever)

import qualified Miso as M
import qualified Miso.Html as H
import qualified Miso.Html.Property as P

import Miso.CSS (Color (..))
import qualified Miso.Canvas as Canvas

import Data.IntSet (IntSet)
import qualified Data.IntSet as IntSet
-- import Debug.Trace (trace)

import qualified Language.Javascript.JSaddle as JSaddle
import qualified Miso.CSS as CSS
import Miso.Canvas (TextAlignType (TextAlignCenter))

import Control.Concurrent (MVar, forkIO, newEmptyMVar, putMVar, readMVar, threadDelay)
import Control.Monad.IO.Class (liftIO)
import Network.Socket (withSocketsDo)
import qualified Network.WebSockets as WS

import Data.Foldable (forM_)
import Data.Aeson
import Data.Functor (void)
import qualified Data.Text as T
import GHC.IO (unsafePerformIO)
import qualified Data.ByteString.Lazy as BL
import Data.Text (Text)
import qualified Data.Text.Encoding as TE

squareSize :: Double
squareSize = 32
screenWidth :: Double
screenWidth = squareSize * 15
screenHeight :: Double
screenHeight = squareSize * 13 + 50

connMVar :: MVar WS.Connection
connMVar = unsafePerformIO newEmptyMVar

main :: String -> Int -> IO ()
main ip port = do
  liftIO $ void $ forkIO $ do
    withSocketsDo $ WS.runClient ip port "/" $ \conn -> do
      putStrLn "Connected to Server!"
      putMVar connMVar conn
      
      let waitForever = threadDelay maxBound
      waitForever
    
  putStrLn "Starting game..."
  M.run $ M.startApp app
  where
    app =
      (M.component initModel Client.update view)
        { M.initialAction = Just MsgGetTime
        , M.subs = [M.keyboardSub MsgKeyEvent, wsSub]
        }

wsSub :: M.Sub Msg
wsSub dispatch = do
  dispatch MsgNoOp 

  JSaddle.liftJSM $ forever $ do
    conn <- M.liftIO $ readMVar connMVar
    raw <- M.liftIO $ WS.receiveData conn
    -- M.liftIO $ putStrLn $ "Got raw: " <> T.unpack raw 
    dispatch (MsgRawJSON raw) -- for debug json view on top

    case textToViewData raw of
      Just message -> 
        dispatch (MsgServerUpdate message)
      Nothing -> do
        M.liftIO $ putStrLn "ERROR: Failed to decode server message"
        dispatch MsgNoOp

type Id = Int

data ServerMessage = ServerMessage
  { bid :: Id
  , gameState :: BombermanGame
  } deriving (Show, Eq)

instance FromJSON ServerMessage where
  parseJSON = withObject "ServerMessage" $ \v -> do
    bid <- v .: "pid"
    gameState <- v .: "game"
    return ServerMessage
      { bid = bid
      , gameState = gameState
      } 

textToViewData :: Text -> Maybe ServerMessage
textToViewData = decode . BL.fromStrict . TE.encodeUtf8

playSound :: String -> M.Transition Model Msg
playSound filename = M.io $ do
  cons <- JSaddle.jsg ("Audio" :: String)
  audio <- JSaddle.new cons ["assets/sounds/" <> filename]
  _ <- audio JSaddle.# ("play" :: String) $ ()
  pure MsgNoOp

type AnimationFrames = [M.Image]

data PlayerSprites = PlayerSprites
  { front :: AnimationFrames
  , left :: AnimationFrames
  , right :: AnimationFrames
  , back :: AnimationFrames
  }

instance JSaddle.FromJSVal PlayerSprites where
  fromJSVal v = do
    (f,l,r,b) <- JSaddle.fromJSValUnchecked v
    pure $ Just $ PlayerSprites f l r b

instance JSaddle.ToJSVal PlayerSprites where
  toJSVal st =
    JSaddle.toJSVal
      ( st.front
      , st.left
      , st.right
      , st.back
      )

data ExplosionSprites = ExplosionSprites
  { base :: AnimationFrames
  , x :: AnimationFrames
  , y :: AnimationFrames
  }

instance JSaddle.FromJSVal ExplosionSprites where
  fromJSVal v = do
    (b,x,y) <- JSaddle.fromJSValUnchecked v
    pure $ Just $ ExplosionSprites b x y

instance JSaddle.ToJSVal ExplosionSprites where
  toJSVal st =
    JSaddle.toJSVal
      ( st.base
      , st.x
      , st.y
      )

data CanvasState = CanvasState
  { player1 :: PlayerSprites
  , player2 :: PlayerSprites
  , player3 :: PlayerSprites
  , player4 :: PlayerSprites
  , bomb :: AnimationFrames
  , explosion :: ExplosionSprites
  , floorBlock :: M.Image
  , hardBlock :: M.Image
  , softBlock :: M.Image
  , fireUp :: AnimationFrames
  , bombUp :: AnimationFrames
  , speedUp :: AnimationFrames
  }

instance JSaddle.FromJSVal CanvasState where
  fromJSVal v = do
    ((player1, player2, player3, player4), bomb, explosion, (floorBlock, hardBlock, softBlock), (fireUp, bombUp, speedUp)) <- JSaddle.fromJSValUnchecked v
    pure $ Just $ CanvasState
      player1 player2 player3 player4 bomb explosion floorBlock hardBlock softBlock fireUp bombUp speedUp

instance JSaddle.ToJSVal CanvasState where
  toJSVal st = 
    JSaddle.toJSVal -- grouped to avoid tuple arity limit
      ( ( st.player1
        , st.player2
        , st.player3
        , st.player4
        )
      , st.bomb
      , st.explosion
      , ( st.floorBlock
        , st.hardBlock
        , st.softBlock
        )
      , ( st.fireUp
        , st.bombUp
        , st.speedUp
        )
      )

initCanvas :: M.DOMRef -> Canvas.Canvas CanvasState
initCanvas _ = JSaddle.liftJSM $ do
  let
    loadPS n = do
      front <- traverse (M.newImage . M.ms) [ "assets/images/p" <> show (n :: Int) <> "_front" <> suffix <> ".png" | suffix <- ["","1","2"]]
      left <- traverse (M.newImage . M.ms) [ "assets/images/p" <> show (n :: Int) <> "_left" <> suffix <> ".png" | suffix <- ["","1","2"]]
      right <- traverse (M.newImage . M.ms) [ "assets/images/p" <> show (n :: Int) <> "_right" <> suffix <> ".png" | suffix <- ["","1","2"]]
      back <- traverse (M.newImage . M.ms) [ "assets/images/p" <> show (n :: Int) <> "_back" <> suffix <> ".png" | suffix <- ["","1","2"]]
      pure PlayerSprites {front, left, right, back}
    
    loadES = do
      base <- traverse (M.newImage . M.ms) [ "assets/images/explosion_base" <> show (i::Int) <> ".png" | i <- [0..6]]
      x <- traverse (M.newImage . M.ms) [ "assets/images/explosion_x" <> show (i::Int) <> ".png" | i <- [0..6]]
      y <- traverse (M.newImage . M.ms) [ "assets/images/explosion_y" <> show (i::Int) <> ".png" | i <- [0..6]]
      pure ExplosionSprites {base, x, y}
  
  player1 <- loadPS 1
  player2 <- loadPS 2
  player3 <- loadPS 3
  player4 <- loadPS 4
  bomb <- traverse (M.newImage . M.ms) ["assets/images/bomb" <> show (i :: Int) <> ".png" | i <- [1..3]]
  explosion <- loadES
  floorBlock <- M.newImage "assets/images/floor_block.png"
  hardBlock <- M.newImage "assets/images/hard_block.png"
  softBlock <- M.newImage "assets/images/s_wall.png"
  fireUp <- traverse (M.newImage . M.ms) ["assets/images/powerups/fire_" <> show (i :: Int) <> ".png" | i <- [0..1]]
  bombUp <- traverse (M.newImage . M.ms) ["assets/images/powerups/bomb_" <> show (i :: Int) <> ".png" | i <- [0..1]]
  speedUp <- traverse (M.newImage . M.ms) ["assets/images/powerups/speed_" <> show (i :: Int) <> ".png" | i <- [0..1]]
  pure $
    CanvasState
      { player1 = player1 
      , player2 = player2 
      , player3 = player3 
      , player4 = player4 
      , bomb = bomb
      , explosion = explosion
      , floorBlock = floorBlock
      , hardBlock = hardBlock
      , softBlock = softBlock
      , fireUp = fireUp
      , bombUp = bombUp
      , speedUp = speedUp
      }

data Model = Model
  { pid :: Id
  , game :: BombermanGame
  , intSet :: IntSet
  , debugJSON :: T.Text
  } deriving (Show, Eq)

initModel :: Model
initModel =
  Model
    { pid  = -1
    , game = makeBombermanGame 0
    , intSet = IntSet.empty
    , debugJSON = "Waiting for server..."
    }

data Msg
  = MsgGetTime
  | MsgSetTime Double
  | MsgKeyEvent IntSet
  | MsgServerUpdate ServerMessage
  | MsgRawJSON T.Text
  | MsgNoOp
  deriving (Show, Eq)

update :: Msg -> M.Transition Model Msg
---
update MsgGetTime = do
  M.io $ do
    date <- M.newDate
    milli <- M.getMilliseconds date
    pure $ MsgSetTime milli
---
update (MsgSetTime _) = do
  model <- M.get
  let 
    keyPressed = (flip IntSet.member) model.intSet

  -- Handle Input
  if keyPressed 38 || keyPressed 87 then do
    M.io $ M.liftIO $ do
      conn <- readMVar connMVar
      WS.sendTextData conn ("W" :: T.Text)
      pure MsgNoOp
  else if keyPressed 40 || keyPressed 83 then do
    M.io $ M.liftIO $ do
      conn <- readMVar connMVar
      WS.sendTextData conn ("S" :: T.Text)
      pure MsgNoOp
  else if keyPressed 37 || keyPressed 65 then do
    M.io $ M.liftIO $ do
      conn <- readMVar connMVar
      WS.sendTextData conn ("A" :: T.Text)
      pure MsgNoOp
  else if keyPressed 39 || keyPressed 68 then do
    M.io $ M.liftIO $ do
      conn <- readMVar connMVar
      WS.sendTextData conn ("D" :: T.Text)
      pure MsgNoOp
  else do
    pure ()

  when (keyPressed 32) $ do
    M.io $ M.liftIO $ do
      conn <- readMVar connMVar
      WS.sendTextData conn ("BOMB" :: T.Text)
      pure MsgNoOp
       
  M.issue MsgGetTime
---
update (MsgKeyEvent intSet) = do
  M.modify $ \model -> model {intSet = intSet}
---
update (MsgServerUpdate message) = do
  model <- M.get

  -- Play sounds based on new model
  let
    game = model.game
    game' = message.gameState
  when (length game.explosions < length game'.explosions) $ do
    playSound ("Explosion" <> show (game'.timer `mod` 3) <> ".wav")
  
  forM_ game.players $ \oldP -> do
    case find (\p -> p.id == oldP.id) game'.players of
      Just newP -> do
         when (oldP.state /= Defeated && newP.state == Defeated && newP.id /= model.pid) $ do
             playSound ("Dead" <> show (game'.timer `mod` 3) <> ".wav")
      Nothing -> pure ()
  
  case find (\b -> b.id == model.pid) game.players of
    Nothing -> pure ()
    Just player -> do
      case find (\b -> b.id == message.bid) game'.players of
        Nothing -> pure ()
        Just player' -> do
          when (any (\attr -> attr player < attr player') [(.bombRange), (.maxBombs), (.speed)]) $ do
            playSound ("PowerUp" <> show (game'.timer `mod` 3) <> ".wav")
  
          when (0 < game.timer && game'.timer <= 0) $ do
            if player'.state /= Defeated then do
              playSound "Victory0.wav"
            else if all (\p -> p.state == Defeated) game'.players then do
              playSound "Draw0.wav"
            else do
              playSound "Lose.wav"

  M.modify $ \model' -> model' { pid = message.bid, game = game' }
---
update (MsgRawJSON raw) = do
  M.modify $ \model -> model { debugJSON = raw }
---
update MsgNoOp = pure ()

view :: Model -> M.View Model Msg
view model =
  H.div_ []
    ( [ H.textarea_ [P.rows_ "30", P.cols_ "50"] [M.text $ M.ms $ show model]
      , H.br_ []
      , Canvas.canvas
          [ P.width_ (M.ms screenWidth)
          , P.height_ (M.ms screenHeight)
          ]
          initCanvas
          (viewCanvas model)
      ] <> preloadImgs )
  where
    preloadImgs = map
      (\src -> H.img_
        [ CSS.style_ [CSS.display "none"]
        , P.src_ $ M.ms src
        ])
      ["assets/images/" <> name <> ".png" 
      | name <-
        ["hard_block", "floor_block", "s_wall"]
        <> ["bomb" <> show (i :: Int) | i <- [1..3]]
        <> ["p" <> show (p :: Int) <> "_" <> face <> end 
          | p <- [1..4], face <- ["front", "left", "right", "back"], end <- ["", "1", "2"]]
        <> ["powerups/" <> pup <> "_" <> show (i :: Int)
          | pup <- ["fire", "bomb", "speed"], i <- [0..1]]
      ]

viewCanvas :: Model -> CanvasState -> Canvas.Canvas ()
viewCanvas model canvasState = do
  -- Black background; clears graphics of previous frame
  Canvas.fillStyle (Canvas.ColorArg (RGB 0 0 0))
  Canvas.fillRect (0, 0, screenWidth, screenHeight)

  drawWorld 0 50
  drawTimer (screenWidth/2) 0
  when (model.game.isGameDone && model.game.timer <= 0) $ do
    drawResult (screenWidth/2) (screenHeight/2)

  where
    drawWorld :: Double -> Double -> Canvas.Canvas ()
    drawWorld ogx ogy = do
      let 
        drawImg (s,x,y,szx,szy) = Canvas.drawImage' (s,ogx+x,ogy+y,szx,szy)

      -- draw Grid
      forM_ [0..model.game.grid.rows-1] $ \r -> do
        forM_ [0..model.game.grid.cols-1] $ \c -> do
          let
            sprite = case model.game.grid.objs !! r !! c of
              HardBlock -> canvasState.hardBlock
              SoftBlock -> canvasState.softBlock
              PoweredFloor pup -> case pup of
                FireUp -> canvasState.fireUp !! ((model.game.timer `div` model.game.ticksPerSec) `mod` length canvasState.fireUp)
                BombUp -> canvasState.bombUp !! ((model.game.timer `div` model.game.ticksPerSec) `mod` length canvasState.bombUp)
                SpeedUp -> canvasState.speedUp !! ((model.game.timer `div` model.game.ticksPerSec) `mod` length canvasState.speedUp)
              _ -> canvasState.floorBlock
          drawImg (sprite, squareSize*fromIntegral c, squareSize*fromIntegral r, squareSize, squareSize)

      -- Draw Bombs
      forM_ model.game.bombs $ \bomb -> do
        let
          (r,c) = bomb.cell
          x = fromIntegral c * squareSize
          y = fromIntegral r * squareSize

          frames = canvasState.bomb
          sprite = reverse frames !! min ((bomb.fuse * length frames) `div` model.game.ticksPerSec) (length frames-1)
        drawImg (sprite, x, y, squareSize, squareSize)
      
      -- Draw Explosions
      forM_ model.game.explosions $ \explosion -> do
        let
          (r,c) = explosion.cell
          (br,bc) = explosion.ogBomb
          x = fromIntegral c * squareSize
          y = fromIntegral r * squareSize

          frames
            | (r,c) == (br,bc) = canvasState.explosion.base
            | r == br = canvasState.explosion.x
            | c == bc = canvasState.explosion.y
            | otherwise = canvasState.explosion.base
          
          sprite = frames !! min ((explosion.duration * length frames)`div` model.game.ticksPerSec) (length frames - 1)

        drawImg(sprite, x, y, squareSize, squareSize)

      -- Draw Players (last drew)
      forM_ model.game.players $ \player -> do
        let 
          playerSprite = case player.id of
            1 -> canvasState.player1
            2 -> canvasState.player2
            3 -> canvasState.player3
            _ -> canvasState.player4

          frames = case player.facing of
            South -> playerSprite.front
            West -> playerSprite.left
            East -> playerSprite.right
            North -> playerSprite.back

          sprite = case player.state of
            Moving -> frames !! (model.game.timer `mod` length frames)
            _ -> frames !! 0

        when (player.state /= Defeated) $ do
          drawImg (sprite, fromIntegral player.position.x, fromIntegral player.position.y, squareSize, squareSize)
          let 
             labelX = ogx + fromIntegral player.position.x + (squareSize / 2)
             labelY = ogy + fromIntegral player.position.y - 8
          
          Canvas.font "bold 12px Arial"
          Canvas.textAlign TextAlignCenter
          Canvas.fillStyle (Canvas.ColorArg (RGB 255 255 255)) -- white font
          Canvas.fillText (M.ms $ "P" <> show player.id, labelX, labelY)

    drawTimer :: Double -> Double -> Canvas.Canvas ()
    drawTimer x y = do
      let
        time = model.game.timer `div` model.game.ticksPerSec
        mins = time `div` 60
        sec = time `mod` 60
        format n
          | n < 10 = "0" <> show n
          | otherwise = show n
      Canvas.fillStyle (Canvas.ColorArg (RGB 255 255 255)) -- white font
      Canvas.font "30px arial"
      Canvas.textAlign TextAlignCenter
      Canvas.fillText (M.ms $ format mins <> ":" <> format sec, x, y + 30)

    drawResult :: Double -> Double -> Canvas.Canvas ()
    drawResult x y = do
      let
        alivePlayers = filter (\p -> p.state /= Defeated) model.game.players
        resultMessage = case alivePlayers of
          [player] -> "P" <> show player.id <> " won!"
          _ -> "Draw"
      Canvas.font "bold 50px Arial"
      Canvas.textAlign TextAlignCenter
      Canvas.fillStyle (Canvas.ColorArg (RGB 255 215 0))
      Canvas.fillText (M.ms $ resultMessage, x, y)

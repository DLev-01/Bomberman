{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE RecordWildCards #-}
{-# LANGUAGE DeriveGeneric #-}
{-# LANGUAGE ScopedTypeVariables #-}
{-# LANGUAGE OverloadedRecordDot #-}

module Main where

import Miso
import Miso.String (MisoString, ms, fromMisoString)
import qualified Miso.Html as H
import qualified Miso.Html.Property as P
import Data.Aeson (encode, decode, ToJSON, FromJSON(..), withObject, (.:))
import qualified Data.ByteString.Lazy as BSL
import qualified Data.Text.Encoding as T
import qualified Data.Text as T
import GHC.Generics (Generic)

import qualified Network.WebSockets as WS
import Control.Concurrent (forkIO, threadDelay)
import Control.Monad (forever, void)
import Control.Exception (catch, SomeException)
import Control.Concurrent.STM (atomically)
import Control.Concurrent.STM.TChan (TChan, newTChanIO, readTChan, writeTChan)
import Control.Monad.IO.Class (liftIO) 
import qualified Data.Map as M           
import Language.Javascript.JSaddle.Warp (run)

import Language.Javascript.JSaddle (eval, val, liftJSM, askJSM)
import Language.Javascript.JSaddle.Types (JSM(..))
import Control.Monad.Trans.Reader (runReaderT)

import Bomberman hiding (id) 

--------------------------------------------------------------------------------
-- 3. JAVASCRIPT DRAWING LOGIC
--------------------------------------------------------------------------------
jsDrawGame :: MisoString
jsDrawGame = 
  "window.drawGame = function(gameState) { " <>
  "  var cvs = document.getElementById('game-canvas'); " <>
  "  if (!cvs) return; " <>
  "  var ctx = cvs.getContext('2d'); " <>
  "  var cs = gameState.cellSize; " <>

-- load assets
  "  if (!window.gameImages) { " <>
  "     window.gameImages = {}; " <>
  "     window.gameImages.hard = new Image(); " <>
  "     window.gameImages.hard.src = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAATklEQVR4AezXsQ0AIAhEUcI8DErnBHbsqcQFrMxZfMK15PI6fInHrWdkmiqnQHeQLQUQQAABBBBAAAEEEEAAAQT+EJhVpopHxNPH9HZ8AwAA//9XjctvAAAABklEQVQDAPlf7UHA56dpAAAAAElFTkSuQmCC'; " <>
  "     window.gameImages.soft = new Image(); " <>
  "     window.gameImages.soft.src = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAArElEQVR4AeyUQQrAIAwEg9/Rh3rrC3rzSf6nJQt6KZQNpNpDCouXTZguuinnfO1Uks3fBOi9yw5NgBHEUaus1ANggKw6AyASiARmAqUUUZ2tyUoBgG3A0Q2sn/EBYCxmTl3q2ZQAYBcygFYPAKxDnv4AiASQAFs8evm8ywoA+ra9pJCWXQDQIW+x3QIA1sz4rD8CAOuQpz8AIoF/JMA2IePTF2Jpy88TUKA33QAAAP//QwBaWAAAAAZJREFUAwANKEBfefuniwAAAABJRU5ErkJggg=='; " <>
  "     window.gameImages.floor = new Image(); " <>
  "     window.gameImages.floor.src = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAAO0lEQVR4AezXwQkAMAgDwCJ0sU7V7XUEn4JcIP9wv8T7NycbZzgGECBAgAABAgQIECBAgACB/QLd+S4AAAD//8dd9WMAAAAGSURBVAMAKBk4AaCL+C0AAAAASUVORK5CYIIA'; " <>
  "     window.gameImages.explosion = new Image(); " <>
  "     window.gameImages.explosion.src = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAABh0lEQVRYR+2XsU4DMQyGfaW6hYkRCVV04mH6Kn0D5u5szDxEV6Q+RicqhMTI1KVqC/l9ccmluasTKsxApEjXNMn/xYkdp6JEuR8OP28GA7rbbIgmrsPY1Wuii8ug81U08OP7927tvt9dfXF1TrSsa3rb72m23Vax3FFDkbjMWgDx9wCwmCIrFKweWi0LQBiN6v2XcyDiCgjMH56FA0CxeLz/mRBVKIy5VCffr/x21KivXj2F0hLoDa/gLXisazY7C6OccrtIXAyQA4ExcE0GeCZiABZG6fP5DvFsCAxw8aEBmHgACKN0BZwT4lkQ6IwgxQBTD+CEUZLRTimuhkBHREoGmDUALWE0iItlimsg0IfDNQAWD94CMvIM4lqINMAPVx6uA9993tEGCG+3QrPH4p2WwB8+ZlSLp2gLzizeC8FnwBxADqHZFsReYHYIrdzQPBDZh2Lzy8j6OjZPSMxTMvE+s6Q0dP9iCGUyKoloMi2PQdRvAxmoSMf/34apF/LR4xQW/c234Rcofn16n0k//gAAAABJRU5ErkJgggAA'; " <>
  "     window.gameImages.bomb = new Image(); " <>
  "     window.gameImages.bomb.src = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAABuklEQVR4AeyVzU3DQBCF15G4UgIXGliTArhypIWIAjhTAVWg3OkFNg3QSsx+lgeN7f2ZjYiQUCK97Oz8vPd2Yzkb98efi4H/eQMhhCFMqD1izTdw5/1QAsKI9n3fsbIHxCmYDYhoioTcRwjubb8ndE+73bhiArDJmTAZQBySHBCn5r13PoK9nsHE9fuWFvf1shnGYPqqGtBE08xskVPrZNd17vNwcHr29vXYIX71cNStrmhAE8ym1IbrPkQxSelYTCBMHROsGlkDKXFOCzQBsZhAPF43qR9gQp/65t6ND6c0ZA1Ig6wI8/sCyekVE0txqT8+ewlXa9LA8vQivpo2JriFJaeMJg1IkXUpvu170isgskoaElUDmiMnrntaY7OBc4hjtmqAh6smfur1mwzQlAPCIFe35Ks3kCJBFKRqrTmzAQQFrSKl/qSBKDR7W5UILLX4DuC/IcmZNKBJoxmGdepX46yBKJx03KpeOj1cWQMUMQEB8SlgFo7SbNEAgxBARNwCZpitzVQNQAARhIB9CfQAZkp9UjMZoBlCAHkJ9ABmLDAbEDLIS5A+69pswEps7bsYOPsN1H6KbwAAAP//fZKtTQAAAAZJREFUAwA2bdZB9ZSH/wAAAABJRU5ErkJggg=='; " <>
  "  } " <>
  
  -- clear canvas
  "  ctx.clearRect(0, 0, cvs.width, cvs.height); " <>

  "  var rows = gameState.grid.rows; " <>
  "  var cols = gameState.grid.cols; " <>
  "  var objs = gameState.grid.objs; " <>
  
  "  for (var r = 0; r < rows; r++) { " <>
  "      for (var c = 0; c < cols; c++) { " <>
  "           var obj = objs[r][c]; " <>
  "           var type = (typeof obj === 'string') ? obj : obj.tag; " <>

  "           ctx.fillStyle = '#2E8B57'; " <> 
  "           ctx.fillRect(c * cs, r * cs, cs, cs); " <>

  -- draw blocks
  "           if (type === 'HardBlock') { " <>
  "               if (window.gameImages.hard.complete && window.gameImages.hard.naturalWidth !== 0) { " <>
  "                   ctx.drawImage(window.gameImages.hard, c * cs, r * cs, cs, cs); " <>
  "               } else { " <>
  "                   ctx.fillStyle = '#2F4F4F'; ctx.fillRect(c * cs, r * cs, cs, cs); " <>
  "               } " <>
  "           } else if (type === 'SoftBlock') { " <>
  "               if (window.gameImages.soft.complete && window.gameImages.soft.naturalWidth !== 0) { " <>
  "                   ctx.drawImage(window.gameImages.soft, c * cs, r * cs, cs, cs); " <>
  "               } else { " <>
  "                   ctx.fillStyle = '#A0522D'; ctx.fillRect(c * cs, r * cs, cs, cs); " <>
  "               } " <>
  "           } else if (type === 'Floor') { " <>
  "               if (window.gameImages.floor.complete && window.gameImages.floor.naturalWidth !== 0) { " <>
  "                   ctx.drawImage(window.gameImages.floor, c * cs, r * cs, cs, cs); " <>
  "               } else { " <>
  "                   ctx.fillStyle = '#2E8B57'; ctx.fillRect(c * cs, r * cs, cs, cs); " <>
  "               } " <>
  "           } else if (type === 'PoweredFloor') { " <>
  "               ctx.fillStyle = 'gold'; " <>
  "               ctx.fillRect(c * cs, r * cs, cs, cs); " <>
  "           } " <>
  "      } " <>
  "  } " <>

  -- draw explosions
  "  gameState.explosions.forEach(function(e) { " <>
  "     var r = e.cell[0]; " <>
  "     var c = e.cell[1]; " <>
  "     if (window.gameImages.explosion.complete && window.gameImages.explosion.naturalWidth !== 0) { " <>
  "         ctx.drawImage(window.gameImages.explosion, c * cs, r * cs, cs, cs); " <>
  "     } else { " <>
  "         ctx.fillStyle = 'rgba(255, 69, 0, 0.8)'; ctx.fillRect(c * cs, r * cs, cs, cs); " <>
  "     } " <>
  "  }); " <>

  -- draw bombs
  "  gameState.bombs.forEach(function(b) { " <>
  "     var r = b.cell[0]; " <>
  "     var c = b.cell[1]; " <>
  "     if (window.gameImages.bomb.complete && window.gameImages.bomb.naturalWidth !== 0) { " <>
  "         ctx.drawImage(window.gameImages.bomb, c * cs, r * cs, cs, cs); " <>
  "     } else { " <>
  "         ctx.fillStyle = 'rgba(0, 0, 0, 0.8)'; ctx.fillRect(c * cs, r * cs, cs, cs); " <>
  "     } " <>
  "  }); " <>

  -- draw players
  "  gameState.players.forEach(function(p) { " <>
  "      if (p.state === 'Defeated') return; " <>
  "      ctx.fillStyle = 'white'; " <>
  "      if (p.id === 1) ctx.fillStyle = '#00BFFF'; " <> 
  "      ctx.beginPath(); " <>
  "      var cx = p.position.x + cs/2; " <>
  "      var cy = p.position.y + cs/2; " <>
  "      ctx.arc(cx, cy, cs/3, 0, 2*Math.PI); " <>
  "      ctx.fill(); " <>
  "      ctx.fillStyle = 'black'; " <>
  "      ctx.font = '10px Arial'; " <>
  "      ctx.fillText('P'+p.id, cx-6, cy+4); " <>
  "  }); " <>
  "}; "
--------------------------------------------------------------------------------
-- 4. MODEL
--------------------------------------------------------------------------------

data Model = Model
  { status        :: MisoString
  , outgoing      :: TChan String
  , drawQueue     :: TChan MisoString
  , gameData      :: Maybe BombermanGame
  , lastRawJSON   :: MisoString
  } deriving (Eq)

--------------------------------------------------------------------------------
-- 5. ACTIONS
--------------------------------------------------------------------------------
data Action
  = UpdateBoard MisoString
  | ServerConnected
  | ServerError String
  | SendMove String
  | HandleKey KeyCode 
  | NoOp

--------------------------------------------------------------------------------
-- 6. MAIN
--------------------------------------------------------------------------------
main :: IO ()
main = do
  cmdQueue  <- newTChanIO
  drawQ     <- newTChanIO

  run 8000 $ do
    eval jsDrawGame 

    ctx <- askJSM

    liftIO $ forkIO $ forever $ do
        msg <- atomically $ readTChan drawQ
        -- run JSM action with captured context
        runReaderT (unJSM $ eval $ "window.drawGame(" <> msg <> ")") ctx

    startApp App
      { model         = Model "Connecting..." cmdQueue drawQ Nothing ""
      , initialAction = NoOp
      , mountPoint    = Nothing
      , update        = updateModel
      , view          = viewModel
      , events        = defaultEvents
      , subs          = [ nativeWsSub cmdQueue ]
      , logLevel      = Off
      }

--------------------------------------------------------------------------------
-- 7. UPDATE
--------------------------------------------------------------------------------
updateModel :: Action -> Model -> Effect Action Model
updateModel action m =
  case action of
    UpdateBoard msg ->
      let 
          jsonBytes = BSL.fromStrict $ T.encodeUtf8 msg
          decoded :: Maybe BombermanGame
          decoded = decode jsonBytes
      in
      m { gameData = decoded, lastRawJSON = msg } <# do
        liftIO $ atomically $ writeTChan m.drawQueue msg
        pure NoOp

    ServerConnected ->
      noEff m { status = "Connected" }

    ServerError err ->
      noEff m { status = ms $ "Error: " ++ err }

    SendMove moveKey ->
      m <# do
        liftIO $ atomically $ writeTChan (outgoing m) moveKey
        pure NoOp

    HandleKey (KeyCode n) ->
      case n of
        87 -> m <# pure (SendMove "W")     -- W
        65 -> m <# pure (SendMove "A")     -- A
        83 -> m <# pure (SendMove "S")     -- S
        68 -> m <# pure (SendMove "D")     -- D
        32 -> m <# pure (SendMove "BOMB")  -- Spacebar
        13 -> m <# pure (SendMove "BOMB")  -- Enter
        38 -> m <# pure (SendMove "W")     -- Up
        37 -> m <# pure (SendMove "A")     -- Left
        40 -> m <# pure (SendMove "S")     -- Down
        39 -> m <# pure (SendMove "D")     -- Right
        _  -> noEff m

    NoOp -> noEff m

--------------------------------------------------------------------------------
-- 8. SUBSCRIPTION
--------------------------------------------------------------------------------
nativeWsSub :: TChan String -> Sub Action
nativeWsSub queue sink = do
  liftIO $ void $ forkIO $ do
    catch 
      (WS.runClient "127.0.0.1" 15000 "/" $ \conn -> do
          sink ServerConnected
          forkIO $ forever $ do
            moveKey <- atomically $ readTChan queue
            WS.sendTextData conn (T.pack moveKey)
          forever $ do
              msg <- WS.receiveData conn :: IO T.Text
              sink (UpdateBoard (ms msg))
      )
      (\e -> sink (ServerError (show (e :: SomeException))))

--------------------------------------------------------------------------------
-- 9. VIEW
--------------------------------------------------------------------------------
viewModel :: Model -> View Action
viewModel Model{..} = div_ 
  [ P.id_ "app", P.textProp "tabindex" "0", P.boolProp "autofocus" True
  , onKeyDown HandleKey
  , style_ (M.fromList [("outline", "none"), ("text-align", "center")]) 
  ]
  [ h1_ [] [ text "Bomberman" ]
  , div_ [ style_ (M.fromList [("color", "blue"), ("margin-bottom", "10px")]) ] 
         [ text status ]

  , canvas_ 
      [ P.id_ "game-canvas"
      , P.width_ "480"  
      , P.height_ "416" 
      , style_ (M.fromList [("border", "4px solid #333"), ("background", "#eee")])
      ] []
      
  , div_ [ style_ (M.fromList [("margin-top", "10px"), ("font-size", "12px")]) ]
      [ text "Controls: WASD to Move, Space/Enter to Bomb" ]
  , div_ [ style_ (M.fromList [ ("margin-top", "20px")
                              , ("border-top", "2px solid #ccc")
                              , ("padding", "10px")
                              , ("text-align", "left")
                              ]) 
         ]
         [ h3_ [] [ text "Debug Incoming JSON:" ]
         , p_ [ style_ (M.fromList [ ("font-family", "monospace")
                                   , ("font-size", "10px")
                                   , ("white-space", "pre-wrap") -- Plain text wrapping
                                   , ("word-break", "break-all")
                                   , ("background", "#f0f0f0")
                                   , ("padding", "10px")
                                   ]) 
              ]
              [ text lastRawJSON ] 
         ]
  ]
{-# LANGUAGE NoFieldSelectors #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE DeriveGeneric #-}
{-# LANGUAGE ScopedTypeVariables #-}
{-# LANGUAGE StandaloneDeriving #-}

module Main where

import qualified Miso as M
import qualified Miso.Html as H
import qualified Miso.Html.Property as P
import qualified Miso.Html.Event as E
import qualified Data.Aeson as A
import qualified Data.ByteString.Lazy.Char8 as BS
import GHC.Generics (Generic)
import Control.Monad (void)
import Control.Monad.IO.Class (liftIO)
import Control.Concurrent (threadDelay)
import Language.Javascript.JSaddle (eval, liftJSM)

import Bomberman

deriving instance Generic Direction
deriving instance Generic Vec2
deriving instance Generic Bomb
deriving instance Generic GridObject
deriving instance Generic Grid
deriving instance Generic Bomberman
deriving instance Generic BombermanGame

instance A.ToJSON Direction
instance A.ToJSON Vec2
instance A.ToJSON Bomb
instance A.ToJSON GridObject
instance A.ToJSON Grid
instance A.ToJSON Bomberman
instance A.ToJSON BombermanGame

data Model = Model {
  game :: BombermanGame,
  keys :: [Direction],
  animTick :: Int,
  playerStep :: Int,
  playerFacing :: Direction
} deriving (Show, Eq, Generic)

instance A.ToJSON Model where
  toJSON m = A.object 
    [ "game" A..= m.game
    , "playerRender" A..= A.object 
        [ "pid" A..= (1 :: Int) 
        , "facing" A..= dirToStr m.playerFacing
        , "step" A..= m.playerStep
        ]
    ]

dirToStr :: Direction -> String
dirToStr North = "back"
dirToStr South = "front"
dirToStr West = "left"
dirToStr East = "right"

data Msg 
  = MsgInit
  | MsgTick
  | MsgKeyDown M.KeyCode
  | MsgKeyUp M.KeyCode
  | MsgHandleWebSocket A.Value 
  | MsgNoOp
  deriving (Show, Eq)

initModel :: Model
initModel = Model {
  game = makeBombermanGame,
  keys = [],
  animTick = 0,
  playerStep = 0,
  playerFacing = South
}

update :: Msg -> M.Transition Model Msg
update MsgInit = do
  -- start render loop
  M.io $ do
    void $ eval $ M.ms jsDrawFunction
    liftIO $ threadDelay 32000
    pure MsgTick

update MsgTick = do
  model <- M.get
  -- TODO: server should handle this
  -- FOR TESTING ONLY
  let (newGame, isMoving, newFacing) = case model.keys of
              (dir:_) -> (movePlayer model.game 1 dir, True, dir)
              []      -> (model.game, False, model.playerFacing)

  let newTick = model.animTick + 1
  let newStep = 
                if isMoving 
                then if newTick `mod` 10 == 0 
                      then (if model.playerStep == 1 then 2 else 1)
                      else model.playerStep
                else 0

  M.modify $ \m -> m { 
    game = newGame, 
    animTick = newTick, 
    playerStep = if isMoving && newStep == 0 then 1 else newStep, 
    playerFacing = newFacing 
  }
 
  model <- M.get

  -- draw canvas state (render loop)
  M.io $ do
    let jsonStr = M.ms $ BS.unpack $ A.encode model
    void $ eval $ "window.drawGame(" <> jsonStr <> ")"
    
    liftIO $ threadDelay 32000
    pure MsgTick

update (MsgKeyDown (M.KeyCode code)) = do
  -- TODO: send to server
  if code == 32 then
    M.modify $ \m -> m { game = spawnBomb m.game 1 }
  else do
    let dir = keyCodeToDir code
    case dir of
      Just d -> M.modify $ \m -> m { keys = d : filter (/= d) m.keys }
      Nothing -> pure ()

update (MsgKeyUp (M.KeyCode code)) = do
  -- TODO: send to server
  let dir = keyCodeToDir code
  case dir of
    Just d -> M.modify $ \m -> m { keys = filter (/= d) m.keys }
    Nothing -> pure ()

update (MsgHandleWebSocket incomingData) = do
  -- TODO: parse incomingData into new game state
  -- M.modify $ \m -> m { game = newGameState }
  pure ()

update MsgNoOp = pure ()

keyCodeToDir :: Int -> Maybe Direction
keyCodeToDir 37 = Just West
keyCodeToDir 65 = Just West
keyCodeToDir 38 = Just North
keyCodeToDir 87 = Just North
keyCodeToDir 39 = Just East
keyCodeToDir 68 = Just East
keyCodeToDir 40 = Just South
keyCodeToDir 83 = Just South
keyCodeToDir _  = Nothing

view :: Model -> M.View Model Msg
view model =
  H.div_
    [ P.class_ "game-container"
    , P.tabindex_ "0"
    , E.onKeyDown MsgKeyDown
    , E.onKeyUp MsgKeyUp
    ]
    [ H.canvas_ 
        [ P.id_ "gameCanvas"
        , P.width_ "240" 
        , P.height_ "208"
        ] []
    , assetLoader 
    ]

assetLoader :: M.View Model Msg
assetLoader = H.div_ 
  [ P.class_ "assets-hidden" ]
  (concatMap (loadSpriteSet 1) ["front", "back", "left", "right"])
  where
    loadSpriteSet :: Int -> String -> [M.View Model Msg]
    loadSpriteSet pid dir = 
      [ img (name pid dir "")
      , img (name pid dir "1")
      , img (name pid dir "2")
      ]
    
    name pid dir suffix = "p" <> show pid <> "_" <> dir <> suffix
    img n = H.img_ [ P.id_ (M.ms n), P.src_ (M.ms $ "assets/images/" <> n <> ".png") ]

main :: IO ()
main = M.run $ M.startApp app
  where
    app = (M.component initModel update view) 
      { M.styles = [M.Href "assets/style.css"], 
        M.initialAction = Just MsgInit, 
        M.events = M.defaultEvents <> M.keyboardEvents
      }

jsDrawFunction :: String
jsDrawFunction = unlines
  [ "window.drawGame = function(state) {"
  , "  var cvs = document.getElementById('gameCanvas');"
  , "  if (!cvs) return;"
  , "  var ctx = cvs.getContext('2d');"
  , "  var cs = state.game.cellSize;"
  , "  var rows = state.game.grid.rows;"
  , "  var cols = state.game.grid.cols;"
  , ""
  , "  ctx.clearRect(0, 0, cvs.width, cvs.height);"
  , "  ctx.fillStyle = '#3a9e3a';"
  , "  ctx.fillRect(0, 0, cvs.width, cvs.height);"
  , ""
  , "  for (var r = 0; r < rows; r++) {"
  , "    for (var c = 0; c < cols; c++) {"
  , "      var obj = state.game.grid.objs[r][c];"
  , "      var x = c * cs;"
  , "      var y = r * cs;"
  , ""
  , "      var type = (typeof obj === 'string') ? obj : obj.tag;"
  , ""
  , "      if (type === 'HardBlock') {"
  , "        ctx.fillStyle = '#888888';"
  , "        ctx.fillRect(x, y, cs, cs);"
  , "        ctx.strokeStyle = '#555555';"
  , "        ctx.strokeRect(x, y, cs, cs);"
  , "      } else if (type === 'SoftBlock') {"
  , "        ctx.fillStyle = '#ffffff';"
  , "        ctx.fillRect(x, y, cs, cs);"
  , "      }"
  , "    }"
  , "  }"
  , ""
  , "  var players = state.game.players;"
  , "  for (var i = 0; i < players.length; i++) {"
  , "    var p = players[i];"
  , ""
  , "    if (p.bombs && p.bombs.length > 0) {"
  , "      for (var b = 0; b < p.bombs.length; b++) {"
  , "         var bomb = p.bombs[b];"
  , "         var bx = bomb.cell[1] * cs;"
  , "         var by = bomb.cell[0] * cs;"
  , "         ctx.fillStyle = 'red';"
  , "         ctx.beginPath();"
  , "         ctx.arc(bx + cs/2, by + cs/2, cs/2 - 2, 0, 2 * Math.PI);"
  , "         ctx.fill();"
  , "      }"
  , "    }"
  , ""
  , "    var px = p.position.x;"
  , "    var py = p.position.y;"
  , ""
  , "    var isMe = (p.id === 1);"
  , "    var render = state.playerRender;"
  , "    var facing = isMe ? render.facing : 'front';"
  , "    var step = isMe ? render.step : 0;"
  , "    var suffix = step > 0 ? step : '';"
  , ""
  , "    var imgId = 'p' + p.id + '_' + facing + suffix;"
  , "    var img = document.getElementById(imgId);"
  , ""
  , "    if (img && img.complete && img.naturalHeight !== 0) {"
  , "      ctx.drawImage(img, px, py, cs, cs);"
  , "    } else {"
  , "      ctx.fillStyle = 'blue';"
  , "      ctx.fillRect(px, py, cs, cs);"
  , "    }"
  , "  }"
  , "}"
  ]
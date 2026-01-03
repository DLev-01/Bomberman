{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE RecordWildCards #-}
{-# LANGUAGE DeriveGeneric #-}

module Main where

import Miso
import Miso.String (MisoString, ms)
import qualified Miso.Html as H
import qualified Miso.Html.Property as P
import Data.Aeson (encode, ToJSON)
import qualified Data.ByteString.Lazy.Char8 as BSL
import GHC.Generics (Generic)

-- 1. NATIVE SOCKET & CONCURRENCY
import qualified Network.WebSockets as WS
import qualified Data.Text as T
import Control.Concurrent (forkIO, MVar, newEmptyMVar, putMVar, takeMVar)
import Control.Monad (forever, void)
import Control.Exception (catch, SomeException)
import Control.Concurrent.STM (atomically)
import Control.Concurrent.STM.TChan (TChan, newTChanIO, readTChan, writeTChan)

-- 2. HELPER IMPORTS
import Control.Monad.IO.Class (liftIO) 
import qualified Data.Map as M          
import Miso.Types (App(..)) 

-- 3. RUNNER IMPORT (Fixes the main error)
import Language.Javascript.JSaddle.Warp (run)

--------------------------------------------------------------------------------
-- DATA
--------------------------------------------------------------------------------
data PlayerCommand = PlayerCommand
  { playerID :: Int
  , action   :: String
  } deriving (Show, Generic)

instance ToJSON PlayerCommand

data Model = Model
  { gameStateJSON :: MisoString
  , status        :: MisoString
  , outgoing      :: TChan String  -- <--- NEW: The communication pipe
  } 
  -- Removed "deriving (Eq, Show)"

-- Manual Eq instance: Compares the data, ignores the channel
instance Eq Model where
  (Model g1 s1 _) == (Model g2 s2 _) = g1 == g2 && s1 == s2

-- Manual Show instance: Prints the data, hides the channel (prevents errors if you try to print Model)
instance Show Model where
  show (Model g s _) = "Model { gameStateJSON = " ++ show g ++ ", status = " ++ show s ++ " }"

--------------------------------------------------------------------------------
-- ACTIONS
--------------------------------------------------------------------------------
data Action
  = UpdateBoard MisoString
  | ServerConnected
  | ServerError String
  | SendMove String
  | HandleKey KeyCode  -- <--- Add this!
  | NoOp

--------------------------------------------------------------------------------
-- MAIN
--------------------------------------------------------------------------------
main :: IO ()
main = do
  -- 1. Create the channel
  queue <- newTChanIO

  -- 2. Pass it to everything
  run 8000 $ startApp App
    { model         = Model "Waiting..." "Connecting..." queue
    , initialAction = NoOp
    , mountPoint    = Nothing
    , update        = updateModel
    , view          = viewModel
    , events        = defaultEvents
    , subs          = [ nativeWsSub queue ] -- Pass queue here!
    , logLevel      = Off
    }

--------------------------------------------------------------------------------
-- CUSTOM NATIVE SUBSCRIPTION
--------------------------------------------------------------------------------
-- Now takes the channel as an argument
nativeWsSub :: TChan String -> Sub Action
nativeWsSub queue sink = do
  liftIO $ void $ forkIO $ do
    catch 
      (WS.runClient "127.0.0.1" 15000 "/" $ \conn -> do
          sink ServerConnected

          -- THREAD B: The Writer (Model -> Queue -> Socket)
          forkIO $ forever $ do
            -- 1. Wait for a message from the Update loop
            moveKey <- atomically $ readTChan queue
            
            -- 2. Wrap it in the JSON object the server expects
            let cmd = PlayerCommand { playerID = 1, action = moveKey }
            
            -- 3. Send it!
            WS.sendTextData conn (encode cmd)

          -- THREAD A: The Reader (Socket -> Model)
          forever $ do
              msg <- WS.receiveData conn :: IO T.Text
              sink (UpdateBoard (ms msg))
      )
      (\e -> sink (ServerError (show (e :: SomeException))))
--------------------------------------------------------------------------------
-- UPDATE
--------------------------------------------------------------------------------
updateModel :: Action -> Model -> Effect Action Model
updateModel action m =
  case action of
    UpdateBoard msg ->
      noEff m { gameStateJSON = msg }

    ServerConnected ->
      noEff m { status = "Connected to Game Server" }

    ServerError err ->
      noEff m { status = ms $ "Error: " ++ err }

    SendMove moveKey ->
      m <# do
        -- Write the key (e.g., "W") to the channel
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
-- VIEW
--------------------------------------------------------------------------------
-- Add/Check these imports at the top if needed:
-- import Miso.Html.Property (tabindex_, autofocus_)

viewModel :: Model -> View Action
viewModel Model{..} = div_ 
  [ P.id_ "app"
  -- FIX: Use textProp for tabindex
  , P.textProp "tabindex" "0"
  
  -- FIX: Use boolProp for autofocus
  , P.boolProp "autofocus" True
  
  , onKeyDown HandleKey
  , style_ (M.fromList [("outline", "none")]) 
  ]
  [ h1_ [] [ text "Bomberman Client (Native)" ]
  , h3_ [ style_ (M.fromList [("color", "blue")]) ] [ text status ]
  
  , div_ [] 
      [ btn "Up (W)"    "W"
      , btn "Left (A)"  "A"
      , btn "Down (S)"  "S"
      , btn "Right (D)" "D"
      , btn "BOMB"      "BOMB"
      ]

  , hr_ []
  , h4_ [] [ text "Raw Game State from Server:" ]
  , code_ [ style_ (M.fromList [("display", "block"), ("white-space", "pre-wrap")]) ] 
      [ text gameStateJSON ]
  ]
  where
    btn label act = button_ [ onClick (SendMove act) ] [ text label ]
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE NoFieldSelectors #-}
{-# LANGUAGE DuplicateRecordFields #-}

module Client where

import Common
import View

import Data.Aeson
import Data.Functor (void)
import Data.Text (Text)
import qualified Data.IntSet as IntSet
import qualified Data.Text as T
import qualified Data.Text.Encoding as TE
import qualified Data.ByteString.Lazy as BL

-- import Debug.Trace (trace)

import qualified Miso as M
import qualified Language.Javascript.JSaddle as JSaddle

import Control.Monad (when, forever)
import Control.Monad.IO.Class (liftIO)
import Control.Concurrent (MVar, forkIO, newEmptyMVar, putMVar, readMVar, threadDelay)

import Network.Socket (withSocketsDo)
import qualified Network.WebSockets as WS

import GHC.IO (unsafePerformIO)

connMVar :: MVar WS.Connection
connMVar = unsafePerformIO newEmptyMVar

main :: String -> Int -> IO ()
main ip port = do
  liftIO $ void $ forkIO $ do
    withSocketsDo $ WS.runClient ip port "/" $ \conn -> do
      putStrLn "Connected to Server!"
      putMVar connMVar conn
      
      let 
        waitForever = threadDelay maxBound
      waitForever
    
  View.main app
  where
    app =
      (M.component initModel Client.update view)
        { M.initialAction = Just MsgNoOp
        , M.subs = [M.keyboardSub MsgKeyEvent, wsSub]
        }

update :: Msg -> M.Transition Model Msg
update (MsgKeyEvent intSet) = do
  View.update (MsgKeyEvent intSet)
  model <- M.get
  M.io $ M.liftIO $ do  -- extend update
    conn <- readMVar connMVar
    let
      keyPressed = (flip IntSet.member) model.intSet

      sendTxt :: T.Text -> IO ()
      sendTxt = WS.sendTextData conn
    
    if keyPressed 38 || keyPressed 87 then do
      sendTxt "W"
    else if keyPressed 40 || keyPressed 83 then do
      sendTxt "S"
    else if keyPressed 37 || keyPressed 65 then do
      sendTxt "A"
    else if keyPressed 39 || keyPressed 68 then do
      sendTxt "D"
    else do
      pure ()

    when (keyPressed 32) $ do
      sendTxt "BOMB"
    
    pure MsgNoOp
update msg = View.update msg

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

wsSub :: M.Sub Msg
wsSub dispatch = do
  dispatch MsgNoOp 

  JSaddle.liftJSM $ forever $ do
    conn <- M.liftIO $ readMVar connMVar
    raw <- M.liftIO $ WS.receiveData conn
    -- M.liftIO $ putStrLn $ "Got raw: " <> T.unpack raw 

    case textToViewData raw of
      Just smsg -> 
        dispatch (MsgGetGame (smsg.bid, smsg.gameState))
      Nothing -> do
        M.liftIO $ putStrLn "ERROR: Failed to decode server message"
        dispatch MsgNoOp

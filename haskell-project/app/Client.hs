{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE NoFieldSelectors #-}
{-# LANGUAGE DuplicateRecordFields #-}

module Client where

import Common
import View

import Data.Functor (void)
import qualified Data.IntSet as IntSet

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
  putStrLn $ "Connecting to server (port: " <> show port <> ")..."
  liftIO $ void $ forkIO $ do
    withSocketsDo $ WS.runClient ip port "/" $ \conn -> do
      putStrLn "Connected to server!"
      putMVar connMVar conn
      
      let 
        waitForever = threadDelay maxBound
      waitForever
    
  View.main app
  where
    app =
      (M.component initModel Client.update view)
        { M.initialAction = Just MsgGetTime
        , M.subs = [M.keyboardSub MsgKeyEvent, wsSub]
        }

sendClientAction :: ClientAction -> M.Transition Model Msg
sendClientAction action = M.io $ M.liftIO $ do
  conn <- readMVar connMVar
  WS.sendTextData conn (clientAction2Txt action)
  pure MsgNoOp

-- extend View's update
update :: Msg -> M.Transition Model Msg
update (MsgKeyEvent intSet) = do
  let
    keyPressed = (flip IntSet.member) intSet

  if keyPressed 38 || keyPressed 87 then do
    sendClientAction GoUp
  else if keyPressed 40 || keyPressed 83 then do
    sendClientAction GoDown
  else if keyPressed 37 || keyPressed 65 then do
    sendClientAction GoLeft
  else if keyPressed 39 || keyPressed 68 then do
    sendClientAction GoRight
  else do
    pure ()

  when (keyPressed 32) $ do
    sendClientAction FireBomb
  
  View.update (MsgKeyEvent intSet)
update msg = View.update msg

wsSub :: M.Sub Msg
wsSub dispatch = do
  JSaddle.liftJSM $ forever $ do
    conn <- M.liftIO $ readMVar connMVar
    raw <- M.liftIO $ WS.receiveData conn
    -- M.liftIO $ putStrLn $ "Got raw: " <> T.unpack raw 

    case decodeViewData raw of
      Just viewData -> 
        dispatch (MsgGetGame (viewData.playerID, viewData.gameState))
      Nothing -> do
        M.liftIO $ putStrLn "ERROR: Failed to decode server message"
        dispatch MsgNoOp

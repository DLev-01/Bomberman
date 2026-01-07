{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE NoFieldSelectors #-}
{-# LANGUAGE DeriveGeneric #-}
{-# LANGUAGE DuplicateRecordFields #-}

module Server where

import Common
import Bomberman

import Data.Time.Clock (getCurrentTime)
import Data.Time.Clock.POSIX (utcTimeToPOSIXSeconds)

import Control.Exception (finally)
import Control.Monad (forM_, forever, when)
import Control.Monad.State (execState)
import Control.Concurrent (MVar, newMVar, modifyMVar_, readMVar, threadDelay, forkIO)

import qualified Network.WebSockets as WS

type Id = Int

data Client = Client {
  cid :: Id,
  conn :: WS.Connection
}

data ServerState = ServerState {
  clients :: [Client],
  game :: BombermanGame,
  requiredPlayers :: Int
}

newServerState :: Int -> Int -> Int -> ServerState
newServerState nPlayers time seed = ServerState {
  clients = [],
  game = initGame {
    timer = time * initGame.ticksPerSec
  },
  requiredPlayers = nPlayers
}
  where
    initGame = makeBombermanGame seed

numClients :: ServerState -> Int
numClients = length . (.clients)

clientExists :: Client -> ServerState -> Bool
clientExists client = any ((== client.cid) . (.cid)) . (.clients)

addClient :: Client -> ServerState -> ServerState
addClient client sstate = sstate {
  clients = client : sstate.clients,
  game = execState (spawnPlayer client.cid) sstate.game
  }

removeClient :: Client -> ServerState -> ServerState
removeClient client sstate = sstate {clients = filter ((/= client.cid) . (.cid)) sstate.clients} 

broadcast :: ServerState -> IO ()
broadcast state = do
  forM_ state.clients $ \client -> do
    let 
      viewData = ViewData
        { playerID = client.cid
        , gameState = state.game
        }
      txt = viewData2Txt viewData 
    WS.sendTextData client.conn txt

main :: Int -> Int -> Int -> IO ()
main nPlayers timeSeconds port = do
  time <- getCurrentTime
  let
    seed = round $ utcTimeToPOSIXSeconds time

  state <- newMVar (newServerState nPlayers timeSeconds seed)
  _ <- forkIO $ loopGame state
  putStrLn ("Server listening on 127.0.0.1:" <> show port)
  putStrLn $ "Waiting for " <> show nPlayers <> " players..."
  WS.runServer "127.0.0.1" port $ application state

application :: MVar ServerState -> WS.ServerApp
application state pending = do
  conn <- WS.acceptRequest pending
  sstate <- readMVar state
  let
    client = Client {
      cid = numClients sstate + 1,
      conn = conn
    }

  WS.withPingThread conn 30 (return ()) $ do
    modifyMVar_ state $ \s -> do
      let 
        s' = addClient client s
      putStrLn $ "Client " <> show client.cid <> " connected."  
      pure s'
    
    flip finally (disconnect client) $ do
      talk client state
  
  where
    disconnect client = do
      putStrLn "Client disconnected."
      modifyMVar_ state $ \s -> pure (removeClient client s)
      broadcast =<< readMVar state

talk :: Client -> MVar ServerState -> IO ()
talk client state = forever $ do
  msg <- WS.receiveData client.conn

  case txt2ClientAction msg of
    Just GoUp     -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer client.cid North) s.game}
    Just GoLeft   -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer client.cid West) s.game}
    Just GoDown   -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer client.cid South) s.game}
    Just GoRight  -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer client.cid East) s.game}
    Just FireBomb -> modifyMVar_ state $ \s -> pure s {game = execState (spawnBomb client.cid) s.game}
    _      -> putStrLn $ "Unknown action received: " ++ show msg
  
-- game loops in background until termination
loopGame :: MVar ServerState -> IO ()
loopGame state = do
  waitForPlayers
  putStrLn "Players Complete! Game Started."

  forever $ do
    s <- readMVar state
    broadcast s
  
    modifyMVar_ state $ \s' -> pure s' {game = execState update s'.game}

    threadDelay (second `div` s.game.ticksPerSec)
  where
    second = 1000000  -- µs

    waitForPlayers = do
      s <- readMVar state
      when (length s.clients < s.requiredPlayers) $ do
        threadDelay second -- wait 1 second and check again
        waitForPlayers

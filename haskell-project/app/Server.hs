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

data Client = Client {
  cid :: Id,
  conn :: WS.Connection
}

type Event = (Client, ClientAction)

data ServerState = ServerState {
  clients :: [Client],
  game :: BombermanGame,
  requiredPlayers :: Int,
  eventQueue :: [Event]
}

newServerState :: Int -> Int -> Int -> ServerState
newServerState nPlayers time seed = ServerState {
  clients = [],
  game = initGame' {
    timer = time * initGame'.ticksPerSec
  },
  requiredPlayers = nPlayers,
  eventQueue = []
}
  where
    initGame' = initGame seed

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
    WS.sendTextData client.conn (encodeViewData viewData)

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
    Just action -> modifyMVar_ state $ \s -> pure s {eventQueue = s.eventQueue <> [(client, action)]}
    _      -> putStrLn $ "Unknown action received: " ++ show msg
  
-- game loops in background until termination
loopGame :: MVar ServerState -> IO ()
loopGame state = do
  waitForPlayers
  putStrLn "Players Complete! Game Started."

  forever $ do
    s <- readMVar state
    broadcast s
  
    -- process all client events
    forM_ s.eventQueue $ \(client, action) -> do
      case action of
        GoUp -> modifyMVar_ state $ \s' -> pure s' {game = execState (movePlayer client.cid North) s'.game}
        GoDown -> modifyMVar_ state $ \s' -> pure s' {game = execState (movePlayer client.cid South) s'.game}
        GoLeft -> modifyMVar_ state $ \s' -> pure s' {game = execState (movePlayer client.cid West) s'.game}
        GoRight -> modifyMVar_ state $ \s' -> pure s' {game = execState (movePlayer client.cid East) s'.game}
        FireBomb -> modifyMVar_ state $ \s' -> pure s' {game = execState (spawnBomb client.cid) s'.game}

    modifyMVar_ state $ \s' -> pure s' {game = execState update s'.game, eventQueue = []}

    threadDelay (second `div` s.game.ticksPerSec)
  where
    second = 1000000  -- µs

    waitForPlayers = do
      s <- readMVar state
      when (length s.clients < s.requiredPlayers) $ do
        threadDelay second -- wait 1 second and check again
        waitForPlayers

{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE NoFieldSelectors #-}
{-# LANGUAGE DeriveGeneric #-}
{-# LANGUAGE DuplicateRecordFields #-}

module Server where

import Bomberman
import Data.Aeson
import Data.Text (Text)
import Control.Exception (finally)
import Control.Monad (forM_, forever, when)
import Control.Monad.State (execState)
import Control.Concurrent (MVar, newMVar, modifyMVar_, readMVar, threadDelay, forkIO)
import qualified Network.WebSockets as WS
import GHC.IO (noDuplicate)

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

newServerState :: Int -> Int -> ServerState
newServerState nPlayers time = ServerState {
  clients = [],
  game = makeBombermanGame {
    timer = time * 40
  },
  requiredPlayers = nPlayers
}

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
      message = object 
        ["pid" .= client.cid
        , "game" .= state.game
        ]
    WS.sendTextData client.conn (encode message)

main :: Int -> Int -> Int -> IO ()
main nPlayers timeSeconds port = do
  state <- newMVar (newServerState nPlayers timeSeconds)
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
  -- sstate <- readMVar state
  -- broadcast =<< readMVar state

  msg <- WS.receiveData client.conn :: IO Text

  let 
    pid = client.cid

  case msg of
    "W"    -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer pid North) s.game}
    "A"    -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer pid West) s.game}
    "S"    -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer pid South) s.game}
    "D"    -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer pid East) s.game}
    "BOMB" -> modifyMVar_ state $ \s -> pure s {game = execState (spawnBomb pid) s.game}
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

    let
      second = 1000000  -- µs
    threadDelay (second `div` s.game.ticksPerSec)
  where
    waitForPlayers = do
       s <- readMVar state
       if length s.clients >= s.requiredPlayers
         then return ()
         else do
           threadDelay 1000000 -- wait 1 second and check again
           waitForPlayers
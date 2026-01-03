{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE NoFieldSelectors #-}
{-# LANGUAGE DeriveGeneric #-}  -- Added for JSON auto-generation

module Main where

import Bomberman
import Data.Aeson
import GHC.Generics (Generic)   -- Added for JSON
import Data.Char (isPunctuation, isSpace)
import Data.Text (Text)
import Control.Exception (finally)
import Control.Monad (forM_, forever)
import Control.Monad.State (execState)
import Control.Concurrent (MVar, newMVar, modifyMVar_, modifyMVar, readMVar, threadDelay, forkIO)
import qualified Data.Text as T
import qualified Data.Text.IO as T 
import qualified Network.WebSockets as WS
import qualified Data.ByteString.Lazy as BSL -- Added for efficient JSON decoding

type Id = Int

data PlayerCommand = PlayerCommand
  { playerID :: Id
  , action   :: String
  } deriving (Show, Generic)

-- Auto-generate the parser
instance FromJSON PlayerCommand

data Client = Client {
  cid :: Id,
  conn :: WS.Connection
}

data ServerState = ServerState {
  clients :: [Client],
  game :: BombermanGame
}

newServerState :: ServerState
newServerState = ServerState {
  clients = [],
  game = makeBombermanGame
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
  forM_ state.clients $ \client -> 
    WS.sendTextData client.conn (encode state.game)

main :: IO ()
main = do
  state <- newMVar newServerState
  forkIO $ loopGame state
  putStrLn "Server listening on 127.0.0.1:15000"
  WS.runServer "127.0.0.1" 15000 $ application state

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
    
    broadcast =<< readMVar state

    flip finally (disconnect client) $ do
      talk client state
  
  where
    disconnect client = do
      putStrLn "Client disconnected."
      modifyMVar_ state $ \s -> pure (removeClient client s)
      broadcast =<< readMVar state

talk :: Client -> MVar ServerState -> IO ()
talk client state = forever $ do
  msg <- WS.receiveData client.conn :: IO BSL.ByteString
  
  case decode msg :: Maybe PlayerCommand of
    Nothing -> do
      T.putStrLn $ "Error: Received invalid JSON from Client " <> T.pack (show client.cid)
    
    Just cmd -> do
      let 
        pid = cmd.playerID
        act = cmd.action

      case act of
        "W"    -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer pid North) s.game}
        "A"    -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer pid West) s.game}
        "S"    -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer pid South) s.game}
        "D"    -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer pid East) s.game}
        "BOMB" -> modifyMVar_ state $ \s -> pure s {game = execState (spawnBomb pid) s.game}
        _      -> putStrLn $ "Unknown action received: " ++ act
      
      broadcast =<< readMVar state

-- game loops in background until termination
loopGame :: MVar ServerState -> IO ()
loopGame state = forever $ do
  s <- readMVar state
  broadcast s
  
  modifyMVar_ state $ \s' -> pure s' {game = execState update s'.game}

  let
    second = 1000000  -- µs
  threadDelay (second `div` s.game.ticksPerSec)

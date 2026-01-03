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

-- 1. Define the JSON structure
data PlayerCommand = PlayerCommand
  { playerID :: Int
  , action   :: String
  } deriving (Show, Generic)

-- Auto-generate the parser
instance FromJSON PlayerCommand

type Client = (Text, WS.Connection)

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
clientExists client = any ((== fst client) . fst) . (.clients)

addClient :: Client -> ServerState -> ServerState
addClient client sstate = sstate {
  clients = client : sstate.clients,
  game = execState (spawnPlayer (length sstate.game.players + 1)) sstate.game
  }

removeClient :: Client -> ServerState -> ServerState
removeClient client sstate = sstate {clients = filter ((/= fst client) . fst) sstate.clients} 

broadcast :: ServerState -> IO ()
broadcast state = do
  forM_ state.clients $ \(_, conn) -> 
    WS.sendTextData conn (encode state.game)

main :: IO ()
main = do
  state <- newMVar newServerState
  forkIO $ loopGame state
  putStrLn "Server listening on 127.0.0.1:15000"
  WS.runServer "127.0.0.1" 15000 $ application state

-- In Server.hs

application :: MVar ServerState -> WS.ServerApp
application state pending = do
  -- 1. Accept the request immediately
  conn <- WS.acceptRequest pending
  
  -- 2. Generate a temporary name (or just use "Player")
  let clientName = "MisoClient" 
      client     = (clientName, conn)

  WS.withPingThread conn 30 (return ()) $ do
      -- 3. Add client to the game state
      modifyMVar_ state $ \s -> do
        let s' = addClient client s
        putStrLn "A Client has connected directly!"
        pure s'
      
      -- 4. Send initial state
      broadcast =<< readMVar state

      -- 5. Start the loop to listen for their commands
      -- We use 'finally' to ensure we remove them if they disconnect
      flip finally (disconnect client) $ do
          talk client state
  
  where
    disconnect client = do
      putStrLn "Client disconnected."
      modifyMVar_ state $ \s -> pure (removeClient client s)
      broadcast =<< readMVar state

-- 2. Updated talk function to handle JSON
talk :: Client -> MVar ServerState -> IO ()
talk (user, conn) state = forever $ do
  -- Receive data as Lazy ByteString
  msg <- WS.receiveData conn :: IO BSL.ByteString
  
  -- FIX: Explicitly tell Haskell to decode into 'Maybe PlayerCommand'
  case decode msg :: Maybe PlayerCommand of
    Nothing -> do
        T.putStrLn $ "Error: Received invalid JSON from " <> user
    
    Just cmd -> do
        -- Now the compiler knows 'cmd' is a PlayerCommand, so dot notation works
        let pid = cmd.playerID
            act = cmd.action

        case act of
            "W"    -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer pid North) s.game}
            "A"    -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer pid West) s.game}
            "S"    -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer pid South) s.game}
            "D"    -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer pid East) s.game}
            "BOMB" -> modifyMVar_ state $ \s -> pure s {game = execState (spawnBomb pid) s.game}
            _      -> putStrLn $ "Unknown action received: " ++ act
        
        broadcast =<< readMVar state

loopGame :: MVar ServerState -> IO ()
loopGame state = forever $ do
  s <- readMVar state
  broadcast s
  
  modifyMVar_ state $ \s' -> pure s' {game = execState update s'.game}

  let
    second = 1000000 
  threadDelay (second `div` s.game.ticksPerSec)

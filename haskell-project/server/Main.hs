{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE NoFieldSelectors #-}

module Main where

import Bomberman
import Data.Aeson
import Data.Char (isPunctuation, isSpace)
import Data.Text (Text)
import Control.Exception (finally)
import Control.Monad (forM_, forever)
import Control.Monad.State (execState)
import Control.Concurrent (MVar, newMVar, modifyMVar_, modifyMVar, readMVar, threadDelay, forkIO)
import qualified Data.Text as T
import qualified Data.Text.IO as T 
import qualified Network.WebSockets as WS

type Client = (Text, WS.Connection)

data ServerState = ServerState {
  clients :: [Client],
  game :: BombermanGame
}

-- Create a new, initial state:
newServerState :: ServerState
newServerState = ServerState {
  clients = [],
  game = makeBombermanGame
}

-- Get the number of active clients:
numClients :: ServerState -> Int
numClients = length . (.clients)

-- Check if a user already exists (based on username):
clientExists :: Client -> ServerState -> Bool
clientExists client = any ((== fst client) . fst) . (.clients)

-- Add a client (this does not check if the client already exists, you should do
-- this yourself using `clientExists`):
addClient :: Client -> ServerState -> ServerState
addClient client sstate = sstate {clients = client : sstate.clients}

-- Remove a client:
removeClient :: Client -> ServerState -> ServerState
removeClient client sstate = sstate {clients = filter ((/= fst client) . fst) sstate.clients} 

broadcast :: ServerState -> IO ()
broadcast state = do
  forM_ state.clients $ \(_, conn) -> 
    WS.sendTextData conn (encode state.game)

-- The main function first creates a new state for the server, then spawns the
-- actual server. For this purpose, we use the simple server provided by
-- `WS.runServer`.
main :: IO ()
main = do
  state <- newMVar newServerState
  forkIO $ loopGame state
  WS.runServer "127.0.0.1" 15000 $ application state

-- Note that `WS.ServerApp` is nothing but a type synonym for
-- `WS.PendingConnection -> IO ()`.
-- Our application starts by accepting the connection. In a more realistic
-- application, you probably want to check the path and headers provided by the
-- pending request.
-- We also fork a pinging thread in the background. This will ensure the connection
-- stays alive on some browsers.
-- Our main application has the type:
application :: MVar ServerState -> WS.ServerApp
application state pending = do
  conn <- WS.acceptRequest pending
  WS.withPingThread conn 30 (return ()) $ do
    msg <- WS.receiveData conn
    clients <- readMVar state
    case msg of
      _ | not (prefix `T.isPrefixOf` msg) ->
          WS.sendTextData conn ("Wrong announcement" :: Text)
        | any ($ fst client)
          [T.null, T.any isPunctuation, T.any isSpace] ->
          WS.sendTextData conn ("Name cannot " <>
            "contain punctuation or whitespace, and " <>
            "cannot be empty" :: Text)
        | clientExists client clients ->
          WS.sendTextData conn ("User already exists" :: Text)
        | otherwise -> flip finally disconnect $ do
          modifyMVar_ state $ \s -> do
            let 
              s' = addClient client s
            WS.sendTextData conn $
              "Welcome! Users: " <>
              T.intercalate ", " (map fst s.clients)
            pure s'
          
          broadcast =<< readMVar state

          talk client state
        where
          prefix     = "Hi! I am "
          client     = (T.drop (T.length prefix) msg, conn)
          disconnect = do
            -- Remove client and return new state
            modifyMVar_ state $ \s -> pure (removeClient client s)

            broadcast =<< readMVar state

-- Continues to read messages from a single client until disconnection.
talk :: Client -> MVar ServerState -> IO ()
talk (user, conn) state = forever $ do
  msg <- WS.receiveData conn
  
  case (msg :: Text) of
    "W"  -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer 1 North) s.game}
    "A"  -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer 1 West) s.game}
    "S"  -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer 1 South) s.game}
    "D"  -> modifyMVar_ state $ \s -> pure s {game = execState (movePlayer 1 East) s.game}
    _ -> pure () 
  
  broadcast =<< readMVar state 

-- Runs game loop in background. Shares state with application
loopGame :: MVar ServerState -> IO ()
loopGame state = forever $ do
  s <- readMVar state
  broadcast s
  
  modifyMVar_ state $ \s' -> pure s' {game = execState update s'.game}

  let
    second = 1000000  -- µs
  threadDelay (second `div` s.game.ticksPerSec)

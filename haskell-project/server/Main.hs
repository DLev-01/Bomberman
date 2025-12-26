{-# LANGUAGE DuplicateRecordFields #-}
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE OverloadedStrings #-}

module Main where

import Bomberman 
import Data.Aeson
import Data.Char (isPunctuation, isSpace)
import Data.Monoid (mappend)
import Data.Text (Text)
import Control.Exception (finally)
import Control.Monad (forM_, forever)
import Control.Concurrent (MVar, newMVar, modifyMVar_, modifyMVar, readMVar)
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

-- Send a message to all clients, and log it on stdout:
broadcast :: Text -> ServerState -> IO ()
broadcast message sstate = do
  T.putStrLn message
  forM_ sstate.clients $ \(_, conn) -> WS.sendTextData conn (message)
  forM_ sstate.clients $ \(_, conn) -> WS.sendTextData conn (encode sstate.game)

-- The main function first creates a new state for the server, then spawns the
-- actual server. For this purpose, we use the simple server provided by
-- `WS.runServer`.
main :: IO ()
main = do
  state <- newMVar newServerState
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
      _   | not (prefix `T.isPrefixOf` msg) ->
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
              let s' = addClient client s
              WS.sendTextData conn $
                "Welcome! Users: " <>
                T.intercalate ", " (map fst s.clients)
              broadcast (fst client <> " joined") s'
              return s'
            talk client state
        where
          prefix     = "Hi! I am "
          client     = (T.drop (T.length prefix) msg, conn)
          disconnect = do
            -- Remove client and return new state
            s <- modifyMVar state $ \s ->
              let s' = removeClient client s in return (s', s')
            broadcast (fst client <> " disconnected") s

-- The talk function continues to read messages from a single client until he
-- disconnects. All messages are broadcasted to the other clients.
talk :: Client -> MVar ServerState -> IO ()
talk (user, conn) state = forever $ do
  msg <- WS.receiveData conn
  readMVar state >>= broadcast
    (user `mappend` ": " `mappend` msg)

instance ToJSON Vec2
instance ToJSON Direction
instance ToJSON Grid
instance ToJSON GridObject
instance ToJSON PowerUp
instance ToJSON Bomb
instance ToJSON Explosion
instance ToJSON Bomberman
instance ToJSON BombermanGame where
  toJSON game = object 
    [ "isGameDone" .= game.isGameDone
    , "cellSize" .= game.cellSize
    , "grid" .= game.grid
    , "players" .= game.players
    , "bombs" .= game.bombs
    , "explosions" .= game.explosions
    , "ticksPerSec" .= game.ticksPerSec
    , "timer" .= game.timer
    ] -- excludes rng

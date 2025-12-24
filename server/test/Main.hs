{-# LANGUAGE DuplicateRecordFields #-}
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedRecordDot #-}

module Main (main) where

import MyLib 
import System.IO
import Control.Monad.State

printGame :: BombermanGame -> IO ()
printGame game = do
  mapM_ print game.grid.objs
  print game.players
  print game.bombs

main :: IO ()
main = do
  hSetBuffering stdin NoBuffering
  hSetEcho stdin False  -- hide input
  evalStateT gameLoop makeBombermanGame

gameLoop :: StateT BombermanGame IO ()
gameLoop = do
  game <- get
  liftIO $ print "--"
  liftIO $ printGame game

  c <- liftIO getChar
  case c of 
    'w' -> put $ execState (movePlayer 1 North) game
    'a' -> put $ execState (movePlayer 1 West) game
    's' -> put $ execState (movePlayer 1 South) game
    'd' -> put $ execState (movePlayer 1 East) game
    ' ' -> put $ execState (spawnBomb 1) game
    _ ->  liftIO $ print c

  -- Update game by one tick
  game <- get
  put $ execState update game
  gameLoop 

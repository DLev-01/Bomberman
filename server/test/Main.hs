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
  print game.explosions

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
    'w' -> modify $ execState (movePlayer 1 North)
    'a' -> modify $ execState (movePlayer 1 West)
    's' -> modify $ execState (movePlayer 1 South)
    'd' -> modify $ execState (movePlayer 1 East)
    ' ' -> modify $ execState (spawnBomb 1)
    _ ->  liftIO $ print c

  -- Update game by one tick
  modify $ execState update
  gameLoop 

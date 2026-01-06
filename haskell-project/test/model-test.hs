{-# LANGUAGE DuplicateRecordFields #-}
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedRecordDot #-}

module ModelTest (main) where

import Bomberman
import System.IO
import Data.List (find)
import Control.Monad.State

printGame :: BombermanGame -> IO ()
printGame game = do
  print game.timer
  mapM_ print game.grid.objs
  print game.players
  print game.bombs
  print game.explosions

main :: IO ()
main = do
  hSetBuffering stdin NoBuffering
  hSetEcho stdin False  -- hide input
  evalStateT initGame (makeBombermanGame 67)

initGame :: StateT BombermanGame IO ()
initGame = do
  modify $ execState (spawnPlayer 1)
  gameLoop 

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

  p1 <- player1
  case p1 of 
    Nothing -> pure ()
    Just player -> do
      done <- gets (.isGameDone)
      if player.state == Defeated || done then do
        liftIO $ print "GAMEOVER"
        pure ()
      else do
        gameLoop
  where
    player1 = do
      game <- get
      pure (find (\p -> p.id == 1) game.players)

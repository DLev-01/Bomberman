{-# LANGUAGE DuplicateRecordFields #-}
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedRecordDot #-}

module Main (main) where

import MyLib 
import System.IO

printGame :: BombermanGame -> IO ()
printGame game = do
  mapM_ print game.grid.objs
  print game.players

main :: IO ()
main = do
  hSetBuffering stdin NoBuffering
  hSetEcho stdin False  -- hide input
  gameLoop makeBombermanGame

gameLoop :: BombermanGame -> IO ()
gameLoop game = do
  print "--"
  printGame game
  c <- getChar
  case c of 
    'w' -> do 
      let game' = movePlayer game 1 North
      printGame game'
      gameLoop game'
    'a' -> do
      let game' = movePlayer game 1 West
      printGame game'
      gameLoop game'
    's' -> do
      let game' = movePlayer game 1 South
      printGame game'
      gameLoop game'
    'd' -> do
      let game' = movePlayer game 1 East
      printGame game'
      gameLoop game'
    ' ' -> do
      let game' = spawnBomb game 1
      printGame game'
      gameLoop game'
    _ ->  do
      print c
      gameLoop game

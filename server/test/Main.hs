{-# LANGUAGE DuplicateRecordFields #-}
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedRecordDot #-}

module Main (main) where

import MyLib 
import System.IO

printGame :: BombermanGame -> IO ()
printGame game = do
  mapM_ print game.grid.objs
  print game.player

main :: IO ()
main = do
  hSetBuffering stdin NoBuffering
  hSetEcho stdin False  -- hide input
  gameLoop makeBombermanGame

gameLoop :: BombermanGame -> IO ()
gameLoop game = do
  printGame game
  c <- getChar
  case c of 
    'w' -> do 
      let game' = movePlayer game North
      printGame game'
      gameLoop game'
    'a' -> do
      let game' = movePlayer game West
      printGame game'
      gameLoop game'
    's' -> do
      let game' = movePlayer game South
      printGame game'
      gameLoop game'
    'd' -> do
      let game' = movePlayer game East
      printGame game'
      gameLoop game'
    _ -> gameLoop game

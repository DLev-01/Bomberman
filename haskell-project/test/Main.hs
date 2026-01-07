{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE NoFieldSelectors #-}
{-# LANGUAGE DuplicateRecordFields #-}

module Main where

import Common
import View
import Bomberman

import Control.Monad (when)
import Control.Monad.State (execState)
import Data.Time.Clock (getCurrentTime)
import Data.Time.Clock.POSIX (utcTimeToPOSIXSeconds)
import qualified Data.IntSet as IntSet
import qualified Miso as M

main :: IO ()
main = do
  time <- getCurrentTime
  let
    seed = round $ utcTimeToPOSIXSeconds time
    
    initGame' = (initGame seed) {timer = 69420}
    initModel' = initModel {game = execState (spawnPlayer 1) initGame'}
    initModel'' = initModel' {game = execState (spawnPlayer 2) initModel'.game}

    app =
      (M.component (initModel'') Main.update view)
        { M.initialAction = Just MsgGetTime
        , M.subs = [M.keyboardSub MsgKeyEvent]
        }
  View.main app

update :: Msg -> M.Transition Model Msg
update (MsgSetTime milli) = do
  model <- M.get
  let
    second = 1000 -- ms
    lastMilli = model.lastMilli
    diff = if milli >= lastMilli then milli - lastMilli else second - lastMilli + milli
  
    keyPressed = (flip IntSet.member) model.intSet
  
  -- update every tick
  if (diff * fromIntegral model.game.ticksPerSec >= second) then do
    if keyPressed 38 || keyPressed 87 then do
      M.modify $ \model' -> model' {game = execState (movePlayer 1 North) model'.game}
    else if keyPressed 40 || keyPressed 83 then do
      M.modify $ \model' -> model' {game = execState (movePlayer 1 South) model'.game}
    else if keyPressed 37 || keyPressed 65 then do
      M.modify $ \model' -> model' {game = execState (movePlayer 1 West) model'.game}
    else if keyPressed 39 || keyPressed 68 then do
      M.modify $ \model' -> model' {game = execState (movePlayer 1 East) model'.game}
    else do
      pure ()

    when (keyPressed 32) $ do
      M.modify $ \model' -> model' {game = execState (spawnBomb 1) model'.game}

    -- update game    
    model' <- M.get
    View.update (MsgGetGame (model.pid, execState (Bomberman.update) model'.game))
    
    -- update lastMilli only every tick
    View.update (MsgSetTime milli)
  else do
    M.issue MsgGetTime
update msg = View.update msg

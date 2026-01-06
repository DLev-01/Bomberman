{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE NoFieldSelectors #-}
{-# LANGUAGE DuplicateRecordFields #-}

module Main where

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
    
    initGame = (makeBombermanGame seed) {timer = 69420}
    initModel' = initModel {game = execState (spawnPlayer 1) initGame}
    initModel'' = initModel' {game = execState (spawnPlayer 2) initModel'.game}

    app =
      (M.component (initModel'') Main.update view)
        { M.initialAction = Just MsgNoOp
        , M.subs = [M.keyboardSub MsgKeyEvent]
        }
  View.main app

update :: Msg -> M.Transition Model Msg
update (MsgKeyEvent intSet) = do
  View.update (MsgKeyEvent intSet)
  let
    keyPressed = (flip IntSet.member) intSet
  if keyPressed 38 || keyPressed 87 then do
    M.modify $ \model -> model {game = execState (movePlayer 1 North) model.game}
  else if keyPressed 40 || keyPressed 83 then do
    M.modify $ \model -> model {game = execState (movePlayer 1 South) model.game}
  else if keyPressed 37 || keyPressed 65 then do
    M.modify $ \model -> model {game = execState (movePlayer 1 West) model.game}
  else if keyPressed 39 || keyPressed 68 then do
    M.modify $ \model -> model {game = execState (movePlayer 1 East) model.game}
  else do
    pure ()

  when (keyPressed 32) $ do
    M.modify $ \model -> model {game = execState (spawnBomb 1) model.game}
  
  when (keyPressed 13) $ do
    M.modify $ \model -> model {game = execState (Bomberman.update) model.game}
update msg = View.update msg

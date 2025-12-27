{-# LANGUAGE DuplicateRecordFields #-}
{-# LANGUAGE NamedFieldPuns #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE NoFieldSelectors #-}
{-# LANGUAGE OverloadedStrings #-}

module Bomberman.JSON where

import Bomberman.Model
import Data.Aeson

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

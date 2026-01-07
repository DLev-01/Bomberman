{-# LANGUAGE DuplicateRecordFields #-}
{-# LANGUAGE DeriveAnyClass #-}
{-# LANGUAGE DeriveGeneric #-}
{-# LANGUAGE OverloadedStrings #-}

module Common (
  Vec2(..),
  Direction(..),
  Grid(..),
  GridObject(..),
  PlayerState(..),
  PowerUp(..),
  Bomb(..),
  Explosion(..),
  Bomberman(..),
  BombermanGame(..),
  ViewData(..),
  ClientAction(..),
  makeBombermanGame,
  viewData2Txt,
  txt2ViewData,
  clientAction2Txt,
  txt2ClientAction,
) where

import Bomberman (
  Vec2(..),
  Direction(..),
  Grid(..),
  GridObject(..),
  PlayerState(..),
  PowerUp(..),
  Bomb(..),
  Explosion(..),
  Bomberman(..),
  BombermanGame(..),
  makeBombermanGame
  )

import Data.Text (Text)
import Data.Aeson (FromJSON, decode, encode)
import Data.Aeson.Types (ToJSON)
import GHC.Generics (Generic)
import qualified Data.Text.Encoding as TE
import qualified Data.ByteString.Lazy as BL

type Id = Int

data ViewData = ViewData
  { playerID :: Id
  , gameState :: BombermanGame
  } deriving (Show, Eq, FromJSON, ToJSON, Generic)

viewData2Txt :: ViewData -> Text
viewData2Txt viewData = TE.decodeUtf8 . BL.toStrict . encode $ viewData

txt2ViewData :: Text -> Maybe ViewData
txt2ViewData = decode . BL.fromStrict . TE.encodeUtf8

data ClientAction
  = GoUp
  | GoDown
  | GoLeft
  | GoRight
  | FireBomb
  deriving (Show, Eq, FromJSON, ToJSON, Generic)

clientAction2Txt :: ClientAction -> Text
clientAction2Txt GoUp = "W"
clientAction2Txt GoDown = "S"
clientAction2Txt GoLeft = "A"
clientAction2Txt GoRight = "D"
clientAction2Txt FireBomb = "BOMB"

txt2ClientAction :: Text -> Maybe ClientAction
txt2ClientAction "W" = Just GoUp
txt2ClientAction "S" = Just GoDown
txt2ClientAction "A" = Just GoLeft
txt2ClientAction "D" = Just GoRight
txt2ClientAction "BOMB" = Just FireBomb
txt2ClientAction _ = Nothing

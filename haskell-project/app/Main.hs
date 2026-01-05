{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE NoFieldSelectors #-}

module Main where

import Client (main)
import Server (main)
import System.Environment (getArgs)

main :: IO ()
main = do
  args <- getArgs
  print args

  case args of
    ["--host"] -> Server.main
    [ip, port] -> Client.main ip (read port)
    _ -> pure ()

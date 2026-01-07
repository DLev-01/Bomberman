{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE NoFieldSelectors #-}

module Main where

import Client (main)
import Server (main)
import System.Environment (getArgs)
import Text.Read (readMaybe)
import System.Exit (die)

main :: IO ()
main = do
  args <- getArgs

  case args of
    -- use server: <players 2-4> <time 30-600> --host <port>
    [playersStr, timeStr, "--host", portStr] -> do
       case (readMaybe playersStr, readMaybe timeStr, readMaybe portStr) of
         (Just players, Just seconds, Just port) -> do
            if players < 2 || players > 4 
              then die "Number of players must be 2, 3, or 4."
              else if seconds < 30 || seconds > 600 
                then die "Time must be between 30 and 600 seconds."
                else Server.main players seconds port
         _ -> die "Invalid arguments."

    -- use client: PORT=<client port> -- <ip> <server port>
    [ip, portStr] -> 
       case readMaybe portStr of
         Just port -> Client.main ip port
         Nothing   -> die "Port must be a number."

    _ -> do
      putStrLn "Usage:"
      putStrLn "  Server: -- <players 2-4> <time 30-600> --host <port>"
      putStrLn "  Client: PORT=<client port> -- <ip> <server port>"
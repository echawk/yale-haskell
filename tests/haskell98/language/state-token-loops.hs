{-# LANGUAGE MagicHash, UnboxedTuples #-}
-- Loops over the state token do their work at every turn, though they
-- return nothing: an exception ends them.
module Main where
import Control.Exception
import Data.IORef
import GHC.Exts
import GHC.IO

step :: Int -> IORef Int -> IO ()
step most r = do
  modifyIORef' r (+ 1)
  n <- readIORef r
  if n > most then throwIO (userError "enough") else pure ()

loop :: IORef Int -> State# RealWorld -> (# State# RealWorld, () #)
loop r s = case unIO (step 1000 r) s of (# s1, _ #) -> loop r s1

started :: IORef Int -> State# RealWorld -> (# State# RealWorld, () #)
started r = go
  where
    go :: State# RealWorld -> (# State# RealWorld, () #)
    go s = case unIO (step 3000 r) s of (# s1, _ #) -> go s1

plain :: IORef Int -> IO a
plain r = step 5000 r >> plain r

main :: IO ()
main = do
  r <- newIORef 0
  let run io = do
        x <- try io
        print (x :: Either IOException ())
        readIORef r >>= print
  run (IO (loop r))
  run (IO (started r))
  run (plain r)

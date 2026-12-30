{-# LANGUAGE MagicHash, UnboxedTuples #-}
-- GHC.MVar's constructor, and the MVar# primops under it.
module Main where
import GHC.Exts
import GHC.IO (IO(..))
import GHC.MVar (MVar(..))
import Control.Concurrent.MVar (newEmptyMVar, takeMVar, tryTakeMVar, newMVar)

putStrict :: MVar a -> a -> IO ()
putStrict (MVar m) x = x `seq` IO (\s -> case putMVar# m x s of s1 -> (# s1, () #))

tryPut :: MVar a -> a -> IO Bool
tryPut (MVar m) x = IO (\s -> case tryPutMVar# m x s of (# s1, n #) -> (# s1, isTrue# n #))

tryTake :: MVar a -> IO (Maybe a)
tryTake (MVar m) = IO (\s -> case tryTakeMVar# m s of
  (# s1, 0#, _ #) -> (# s1, Nothing #)
  (# s1, _, x #)  -> (# s1, Just x #))

fresh :: IO (MVar a)
fresh = IO (\s -> case newMVar# s of (# s1, v #) -> (# s1, MVar v #))

main :: IO ()
main = do
  v <- newEmptyMVar
  putStrict v (3 :: Int)
  tryPut v 4 >>= print
  takeMVar v >>= print
  tryTake v >>= print
  tryPut v 5 >>= print
  tryTake v >>= print
  w@(MVar w#) <- fresh
  putStrict w "x"
  IO (readMVar# w#) >>= putStrLn
  MVar v# <- return v
  print (isTrue# (sameMVar# w# w#), v == v)
  IO (\s -> case isEmptyMVar# v# s of (# s1, n #) -> (# s1, isTrue# n #)) >>= print

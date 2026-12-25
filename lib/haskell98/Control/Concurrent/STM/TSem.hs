-- Control.Concurrent.STM.TSem (stm): a semaphore of units.
module Control.Concurrent.STM.TSem (TSem, newTSem, waitTSem, signalTSem, signalTSemN) where

import Control.Monad.STM
import Control.Concurrent.STM.TVar
import Numeric.Natural (Natural)

newtype TSem = TSem (TVar Integer)

instance Eq TSem where
  TSem a == TSem b = a == b

newTSem :: Integer -> STM TSem
newTSem i = i `seq` fmap TSem (newTVar i)

waitTSem :: TSem -> STM ()
waitTSem (TSem t) = do
  i <- readTVar t
  if i <= 0 then retry else writeTVar t $! i - 1

signalTSem :: TSem -> STM ()
signalTSem (TSem t) = do
  i <- readTVar t
  writeTVar t $! i + 1

signalTSemN :: Natural -> TSem -> STM ()
signalTSemN 0 _ = return ()
signalTSemN n (TSem t) = do
  i <- readTVar t
  writeTVar t $! i + toInteger n

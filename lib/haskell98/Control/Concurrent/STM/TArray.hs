-- Control.Concurrent.STM.TArray (stm): an array of TVars, an MArray in
-- STM.
module Control.Concurrent.STM.TArray (TArray) where

import Control.Monad.STM (STM)
import Control.Concurrent.STM.TVar
import Data.Array (Array, bounds, listArray, elems)
import Data.Array.Base (MArray(..))
import qualified Data.Array.Base as B
import Data.Ix (Ix, rangeSize)

newtype TArray i e = TArray (Array i (TVar e))

instance Ix i => Eq (TArray i e) where
  TArray a == TArray b = bounds a == bounds b && elems a == elems b

instance MArray TArray e STM where
  getBounds (TArray a) = return (bounds a)
  newArray b e = do
    tvs <- mapM (const (newTVar e)) [1 .. rangeSize b]
    return (TArray (listArray b tvs))
  unsafeRead (TArray a) i = readTVar (B.unsafeAt a i)
  unsafeWrite (TArray a) i e = writeTVar (B.unsafeAt a i) e

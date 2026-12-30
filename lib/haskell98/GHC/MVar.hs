{-# LANGUAGE MagicHash, PatternSynonyms, ViewPatterns #-}
-- GHC.MVar (base).  An MVar# (GHC.PrimOps) is the cell that an MVar is, so
-- the constructor is the identity.
module GHC.MVar (
    MVar(MVar), newMVar, newEmptyMVar, readMVar, takeMVar, putMVar, tryTakeMVar,
    tryPutMVar, tryReadMVar, isEmptyMVar, addMVarFinalizer
  ) where

import Control.Concurrent.MVar
import GHC.PrimOps (RealWorld, MVar#)
import Unsafe.Coerce (unsafeCoerce)

pattern MVar :: MVar# RealWorld a -> MVar a
pattern MVar v <- (unsafeCoerce -> v)
  where MVar v = unsafeCoerce v
{-# COMPLETE MVar #-}

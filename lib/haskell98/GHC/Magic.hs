{-# LANGUAGE MagicHash #-}
-- GHC.Magic (ghc-prim): identities that direct GHC's optimizer.
module GHC.Magic (
    inline, noinline, lazy, oneShot, runRW#, noinlineConstraint, dataToTag#
  ) where

import GHC.Exts (inline, noinline, lazy, oneShot, runRW#, dataToTag#)

noinlineConstraint :: a -> a
noinlineConstraint x = x

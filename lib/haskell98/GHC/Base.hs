{-# LANGUAGE MagicHash #-}
-- GHC.Base (base), for programs that import primops from it: GHC.Exts
-- and the Prelude's basic types and operations.
module GHC.Base (
    module GHC.Exts, Int, Double, Float, Char, Word, Bool(..), Ordering(..),
    quotInt, remInt, divInt, modInt, minInt, maxInt, ord, unsafeChr, ($!), until, asTypeOf,
    otherwise, id, const, (.), flip, ($), assert, IO(IO),
    module GHC.Err, Maybe(..), String, Eq(..), Ord(..), (&&), (||), not,
    Functor(..), Applicative(..), Alternative(..), Monad(..), MonadPlus(..),
    Semigroup(..), Monoid(..), NonEmpty(..), Void,
    liftA, liftA3, (<**>), (=<<), when, ap, join, liftM, liftM2, liftM3,
    liftM4, liftM5, mapM, sequence, map, (++), foldr, seq
  ) where

import GHC.Exts
import GHC.IO (IO(IO))
import Data.Word (Word)
import Data.Char (ord, chr)
import Data.List.NonEmpty (NonEmpty(..))
import Data.Void (Void, absurd, vacuous)
import Control.Applicative
import Control.Monad
import GHC.Err
import PreludeModern

minInt, maxInt :: Int
minInt = minBound
maxInt = maxBound

quotInt, remInt, divInt, modInt :: Int -> Int -> Int
quotInt = quot
remInt = rem
divInt = div
modInt = mod

unsafeChr :: Int -> Char
unsafeChr = chr

-- | As GHC with assertions off (-O, -fignore-asserts): the value.
assert :: Bool -> a -> a
assert _ x = x

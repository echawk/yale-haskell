-- Unsafe.Coerce (base): a value as any type.  Sound only between types
-- with the same representation (a newtype and its field).
{-# LANGUAGE GADTs, TypeOperators #-}
module Unsafe.Coerce (
    unsafeCoerce, unsafeCoerceUnlifted, unsafeCoerceAddr,
    unsafeEqualityProof, UnsafeEquality(UnsafeRefl)
  ) where

import PreludePrims (primUnsafeCoerce)

unsafeCoerce :: a -> b
unsafeCoerce = primUnsafeCoerce

-- (one representation here: values of unlifted types too; unsafeCoerce#
-- is GHC.Exts's only)
unsafeCoerceUnlifted, unsafeCoerceAddr :: a -> b
unsafeCoerceUnlifted = primUnsafeCoerce
unsafeCoerceAddr = primUnsafeCoerce

-- a proof that is only claimed
data UnsafeEquality a b where
  UnsafeRefl :: UnsafeEquality a a

unsafeEqualityProof :: UnsafeEquality a b
unsafeEqualityProof = primUnsafeCoerce (UnsafeRefl :: UnsafeEquality () ())

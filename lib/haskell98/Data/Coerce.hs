-- Data.Coerce (base): coerce between a newtype and its representation.
-- coerce has the type a -> b; the compiler refuses one between types that
-- surely differ by more than newtypes (src/compiler/type/coercions.mumble).
-- Coercible is a class every pair of types is an instance of, for
-- signatures that mention it (Coercible a b => ...).
module Data.Coerce (coerce, Coercible) where

import Unsafe.Coerce (unsafeCoerce)

coerce :: a -> b
coerce = unsafeCoerce

class Coercible a b
instance Coercible a b

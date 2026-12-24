-- GHC.Magic.Dict (ghc-prim): withDict, a class's dictionary from the value
-- of its one method.
{-# LANGUAGE ConstraintKinds, RankNTypes, ScopedTypeVariables, AllowAmbiguousTypes #-}
module GHC.Magic.Dict (withDict) where

import PreludeModern ()
import Unsafe.Coerce (unsafeCoerce)

-- A class with one method and no superclass has that method as its
-- dictionary (as in GHC), so meth is one of cls.  (GHC's withDict is a
-- method of WithDict cls meth, solved by the compiler, which checks that
-- meth is cls's method's type; this one does not check it.)
newtype WithDict cls r = WithDict (cls => r)

withDict :: forall cls meth r. meth -> (cls => r) -> r
withDict m k = unsafeCoerce (WithDict k :: WithDict cls r) m

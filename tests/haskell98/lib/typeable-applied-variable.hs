-- Typeable of a type variable applied to several types.
{-# LANGUAGE KindSignatures, ScopedTypeVariables, TypeApplications #-}
module Main where
import Data.Kind
import Type.Reflection
c1 :: forall (t :: Type -> Type). Typeable t => TypeRep (t Bool)
c1 = typeRep
c2 :: forall (t :: Type -> Type -> Type). Typeable t => TypeRep (t Bool Int)
c2 = typeRep
c3 :: forall (t :: Type -> Type -> Type) a. (Typeable t, Typeable a) => TypeRep [t a Int]
c3 = typeRep
main = print (c1 @Maybe) >> print (c2 @Either) >> print (c3 @(,) @Char)

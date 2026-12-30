-- forall {k}. in kind and type signatures
{-# LANGUAGE TypeFamilies, StandaloneKindSignatures, PolyKinds #-}
module Main where
import Data.Kind
type C :: forall {k}. (k -> Type) -> Constraint
class C p where c :: p a -> Int
instance C Maybe where c _ = 1
f :: forall {a}. a -> a
f x = x
main = print (f (c (Just 'x')))

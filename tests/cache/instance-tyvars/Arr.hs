module Arr where

infixr 1 >+>

class Arr p where
  ar    :: (a -> b) -> p a b
  (>+>) :: p a b -> p b c -> p a c
  both  :: p a b -> p a c -> p a (b, c)

instance Arr (->) where
  ar = id
  f >+> g = g . f
  both f g x = (f x, g x)

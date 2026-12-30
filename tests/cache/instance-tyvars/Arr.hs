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

-- (the names of these type variables, made by the compiler and numbered, are
-- to meet the one of the instance's a in Wrapped)
class Ap f where
  li2 :: (a -> b -> c) -> f a -> f b -> f c
  pu  :: a -> f a
  m1 :: f a -> f a
  m2 :: f a -> f a
  m3 :: f a -> f a
  m4 :: f a -> f a
  m5 :: f a -> f a
  m6 :: f a -> f a
  m7 :: f a -> f a
  m8 :: f a -> f a
  m9 :: f a -> f a
  m10 :: f a -> f a
  m11 :: f a -> f a
  m12 :: f a -> f a
  m13 :: f a -> f a
  m14 :: f a -> f a
  m15 :: f a -> f a
  m16 :: f a -> f a
  m17 :: f a -> f a
  m18 :: f a -> f a
  m19 :: f a -> f a
  m20 :: f a -> f a
  m21 :: f a -> f a
  m22 :: f a -> f a
  m23 :: f a -> f a
  m24 :: f a -> f a
  m25 :: f a -> f a
  m26 :: f a -> f a
  m27 :: f a -> f a
  m28 :: f a -> f a
  m29 :: f a -> f a
  m30 :: f a -> f a
  m1 = id
  m2 = id
  m3 = id
  m4 = id
  m5 = id
  m6 = id
  m7 = id
  m8 = id
  m9 = id
  m10 = id
  m11 = id
  m12 = id
  m13 = id
  m14 = id
  m15 = id
  m16 = id
  m17 = id
  m18 = id
  m19 = id
  m20 = id
  m21 = id
  m22 = id
  m23 = id
  m24 = id
  m25 = id
  m26 = id
  m27 = id
  m28 = id
  m29 = id
  m30 = id

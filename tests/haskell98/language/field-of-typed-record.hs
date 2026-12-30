{-# LANGUAGE DataKinds, TypeFamilies, UndecidableInstances #-}
-- an instance for the rest of a type-level list, used where a match says what
-- the rest is: HasF r ys i, given, is for xs of x ::& xs
data Nat = Z | S Nat
newtype P a = P Int
data Rec rs where
  Nil :: Rec '[]
  (::&) :: r -> Rec rs -> Rec (r ': rs)
infixr 5 ::&
type family Ix r rs :: Nat where
  Ix r (r ': rs) = 'Z
  Ix r (s ': rs) = 'S (Ix r rs)
class Ix r rs ~ i => HasF r rs i where
  get :: P r -> Rec rs -> r
  set :: r -> Rec rs -> Rec rs
instance HasF r (r ': rs) 'Z where
  get _ (x ::& _) = x
  set x (_ ::& xs) = x ::& xs
instance (HasF r ys i, Ix r (y ': ys) ~ 'S i) => HasF r (y ': ys) ('S i) where
  get p (_ ::& xs) = get p xs
  set r (x ::& xs) = x ::& set r xs
type Has r rs = HasF r rs (Ix r rs)
field :: Has r rs => P r -> Rec rs -> r
field = get
main :: IO ()
main = do
  let v = 'a' ::& True ::& "s" ::& Nil
  print (field (P 0 :: P Bool) v, field (P 0 :: P String) v)
  print (field (P 0 :: P Bool) (set False v))

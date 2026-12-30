-- instances on a list indexed by its elements' types
{-# LANGUAGE DataKinds, GADTs, TypeFamilies, UndecidableInstances #-}
module Main where
import Data.Kind
data HList (ts :: [Type]) where
  HNil :: HList '[]
  (:&) :: t -> HList ts -> HList (t ': ts)
infixr 5 :&
instance Show (HList '[]) where show HNil = "HNil"
instance (Show t, Show (HList ts)) => Show (HList (t ': ts)) where
  showsPrec d (x :& xs) = showParen (d > 5) $ showsPrec 6 x . showString " :& " . showsPrec 5 xs
instance Eq (HList '[]) where _ == _ = True
instance (Eq t, Eq (HList ts)) => Eq (HList (t ': ts)) where
  (x :& xs) == (y :& ys) = x == y && xs == ys
instance Ord (HList '[]) where compare _ _ = EQ
instance (Ord t, Ord (HList ts)) => Ord (HList (t ': ts)) where
  compare (x :& xs) (y :& ys) = compare x y <> compare xs ys
type family (as :: [k]) ++ (bs :: [k]) :: [k] where
  '[] ++ bs = bs
  (a ': as) ++ bs = a ': (as ++ bs)
append :: HList as -> HList bs -> HList (as ++ bs)
append HNil ys = ys
append (x :& xs) ys = x :& append xs ys
type family Len (ts :: [k]) :: Nat' where { Len '[] = 'Z; Len (t ': ts) = 'S (Len ts) }
data Nat' = Z | S Nat'
hlen :: HList ts -> Int
hlen HNil = 0
hlen (_ :& r) = 1 + hlen r
type family All (c :: Type -> Constraint) (ts :: [Type]) :: Constraint where
  All c '[] = ()
  All c (t ': ts) = (c t, All c ts)
showAll :: All Show ts => HList ts -> [String]
showAll HNil = []
showAll (x :& xs) = show x : showAll xs
hhead :: HList (t ': ts) -> t
hhead (x :& _) = x
main = do
  let a = (1::Int) :& "two" :& 'c' :& HNil
  print a
  print (a == a, compare a (2 :& "x" :& 'c' :& HNil))
  print (append a (True :& HNil))
  print (showAll a, hlen a, hhead a)

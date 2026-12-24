-- A constraint over a list of types (type family All) with GADT matches: each
-- match gives the element's constraint and the rest's, for known and variable classes.
{-# LANGUAGE PolyKinds, DataKinds, GADTs, RankNTypes, TypeOperators, TypeFamilies, UndecidableInstances, ConstraintKinds, UndecidableSuperClasses, AllowAmbiguousTypes #-}
module Main where
import Data.Kind
import Data.Proxy
data HList (ts :: [Type]) where { HNil :: HList '[]; (:&) :: t -> HList ts -> HList (t ': ts) }
infixr 5 :&
type family All (c :: k -> Constraint) (ts :: [k]) :: Constraint where { All c '[] = (); All c (t ': ts) = (c t, All c ts) }
data NP (f :: k -> Type) (xs :: [k]) where { Nil :: NP f '[]; (:*) :: f x -> NP f xs -> NP f (x ': xs) }
infixr 5 :*
newtype I a = I a
newtype K a b = K a
collapse :: NP (K a) xs -> [a]
collapse Nil = []
collapse (K a :* r) = a : collapse r
hcmap :: All c xs => proxy c -> (forall x. c x => f x -> g x) -> NP f xs -> NP g xs
hcmap _ _ Nil = Nil
hcmap p f (x :* xs) = f x :* hcmap p f xs
showNP :: All Show xs => NP I xs -> [String]
showNP = collapse . hcmap (Proxy :: Proxy Show) (\(I x) -> K (show x))
eqH :: All Eq ts => HList ts -> HList ts -> Bool
eqH HNil HNil = True
eqH (x :& xs) (y :& ys) = x == y && eqH xs ys
sumH :: All Integral ts => HList ts -> Integer
sumH HNil = 0
sumH (x :& HNil) = toInteger x
sumH (x :& y :& r) = toInteger x + toInteger y * 10 + 100 * sumH r
instance All Show ts => Show (HList ts) where
  show HNil = "HNil"
  show (x :& xs) = show x ++ " :& " ++ show xs
mapShow :: All Show ts => HList ts -> [String]
mapShow l = case l of { HNil -> []; a :& b -> show a : mapShow b }
hlen :: HList ts -> Int
hlen HNil = 0
hlen (_ :& r) = 1 + hlen r
main = do
  let l = (1 :: Int) :& "a" :& True :& HNil
  print l
  print (eqH l l, eqH l (1 :& "b" :& True :& HNil), hlen l, mapShow l)
  print (sumH ((1 :: Int) :& (2 :: Integer) :& (3 :: Int) :& HNil))
  print (showNP (I 'c' :* I (Just 2.5) :* Nil))

-- A family of constraints declared by its standalone kind signature.
-- (its uses with a heterogeneous list)
{-# LANGUAGE PolyKinds, DataKinds, KindSignatures, GADTs, RankNTypes, TypeOperators, StandaloneKindSignatures, TypeFamilies, UndecidableInstances, ConstraintKinds, FlexibleInstances, FlexibleContexts, MultiParamTypeClasses, ScopedTypeVariables, TypeApplications, AllowAmbiguousTypes #-}
import Data.Kind
data HList (ts :: [Type]) where { HNil :: HList '[]; (:&) :: t -> HList ts -> HList (t ': ts) }
infixr 5 :&
type All :: (k -> Constraint) -> [k] -> Constraint
type family All c ts where { All c '[] = (); All c (t ': ts) = (c t, All c ts) }
showH :: All Show ts => HList ts -> [String]
showH HNil = []
showH (x :& xs) = show x : showH xs
data Rec (f :: k -> Type) (ts :: [k]) where { RNil :: Rec f '[]; RCons :: f t -> Rec f ts -> Rec f (t ': ts) }
rmap :: (forall x. f x -> g x) -> Rec f ts -> Rec g ts
rmap _ RNil = RNil
rmap h (RCons a r) = RCons (h a) (rmap h r)
len :: Rec f ts -> Int
len RNil = 0
len (RCons _ r) = 1 + len r
type family Len (ts :: [k]) :: Type where { Len '[] = (); Len (t ': ts) = (Int, Len ts) }
main = do { print (showH ((1::Int) :& "a" :& True :& HNil)); print (len (rmap Just' (RCons [1::Int] (RCons "x" RNil)))) }
newtype J a = Just' [a]

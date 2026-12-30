{-# LANGUAGE KindSignatures, RankNTypes, FlexibleInstances, FlexibleContexts, StandaloneDeriving, UndecidableInstances, TypeFamilies, DataKinds, ConstraintKinds, AllowAmbiguousTypes, TypeApplications, ScopedTypeVariables, DeriveTraversable, QuantifiedConstraints, MultiParamTypeClasses #-}
-- Records whose fields are in a functor of choice, and a class for all of them.
module Main where
-- barbies (higher-kinded data) and free applicatives; validation
import Data.Functor.Identity
import Data.Functor.Const
import Data.Functor.Compose
import Data.Functor.Product
import Data.Kind
import Data.Monoid hiding (Alt, Product)
import Data.Foldable
import Data.Traversable
import Data.Coerce

type family HKD (f :: Type -> Type) a where { HKD Identity a = a; HKD f a = f a }
data Person f = Person { pname :: HKD f String, age :: HKD f Int, tags :: HKD f [Bool] }
deriving instance (forall a. Show a => Show (f a), Show (HKD f String), Show (HKD f Int), Show (HKD f [Bool])) => Show (Person f)

data P2 f = P2 { x :: f Int, y :: f String, z :: Inner f }
data Inner f = Inner { w :: f Bool, v :: f () }
class FunctorB (b :: (k -> Type) -> Type) where bmap :: (forall a. f a -> g a) -> b f -> b g
class FunctorB b => TraversableB b where btraverse :: Applicative e => (forall a. f a -> e (g a)) -> b f -> e (b g)
class FunctorB b => ApplicativeB b where { bpure :: (forall a. f a) -> b f; bprod :: b f -> b g -> b (Product f g) }
class FunctorB b => ConstraintsB b where { type AllB (c :: k -> Constraint) b :: Constraint; baddDicts :: AllB c b => b f -> b (Product (Dict c) f) }
data Dict c a where Dict :: c a => Dict c a

instance FunctorB P2 where bmap f (P2 a b c) = P2 (f a) (f b) (bmap f c)
instance FunctorB Inner where bmap f (Inner a b) = Inner (f a) (f b)
instance TraversableB P2 where btraverse f (P2 a b c) = P2 <$> f a <*> f b <*> btraverse f c
instance TraversableB Inner where btraverse f (Inner a b) = Inner <$> f a <*> f b
instance ApplicativeB P2 where { bpure a = P2 a a (bpure a); bprod (P2 a b c) (P2 a' b' c') = P2 (Pair a a') (Pair b b') (bprod c c') }
instance ApplicativeB Inner where { bpure a = Inner a a; bprod (Inner a b) (Inner a' b') = Inner (Pair a a') (Pair b b') }
instance ConstraintsB P2 where { type AllB c P2 = (c Int, c String, AllB c Inner); baddDicts (P2 a b c) = P2 (Pair Dict a) (Pair Dict b) (baddDicts c) }
instance ConstraintsB Inner where { type AllB c Inner = (c Bool, c ()); baddDicts (Inner a b) = Inner (Pair Dict a) (Pair Dict b) }

bmapC :: forall c b f g. (ConstraintsB b, AllB c b) => (forall a. c a => f a -> g a) -> b f -> b g
bmapC h = bmap go . baddDicts @b @c where { go :: forall a. Product (Dict c) f a -> g a; go (Pair Dict fa) = h fa }
bfoldMap :: (TraversableB b, Monoid m) => (forall a. f a -> m) -> b f -> m
bfoldMap f = getConst . btraverse (Const . f)
bzipWith :: ApplicativeB b => (forall a. f a -> g a -> h a) -> b f -> b g -> b h
bzipWith f a b = bmap (\(Pair p q) -> f p q) (bprod a b)
bshow :: (ConstraintsB b, TraversableB b, AllB Show b) => b Identity -> [String]
bshow = bfoldMap (\(Const s) -> [s]) . bmapC @Show (Const . show . runIdentity)

main :: IO ()
main = do
  let p = Person { pname = "ann", age = 3, tags = [True] } :: Person Identity
      q = Person { pname = Just "bob", age = Nothing, tags = Just [] } :: Person Maybe
  print p
  print q
  let a = P2 (Just 1) Nothing (Inner (Just True) Nothing); d = P2 (Identity 9) (Identity "dflt") (Inner (Identity False) (Identity ()))
      full = bzipWith (\m i -> maybe i Identity m) a d
  print (bshow full)
  print (fmap bshow (btraverse (fmap Identity) a))
  print (fmap bshow (btraverse (Just . Identity . runIdentity) full))
  print (getSum (bfoldMap (Sum . length) a))
  print (bshow (bmap (\(Compose (Identity m)) -> Identity (head m)) (P2 (Compose (Identity [1, 2])) (Compose (Identity ["k"])) (Inner (Compose (Identity [True])) (Compose (Identity [()]))))))

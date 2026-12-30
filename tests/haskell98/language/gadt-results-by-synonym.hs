-- constructors whose result is written with a synonym
{-# LANGUAGE TypeFamilies, DataKinds, GADTs, StandaloneDeriving, RankNTypes #-}
module Main where
import Data.Kind
import Data.Typeable
type Cat k = k -> k -> Type
data FreeCat :: Cat k -> Cat k where
  Nil :: FreeCat f a a
  Cons :: f a b -> FreeCat f b c -> FreeCat f a c
data SBool :: Bool -> Type where
  SFalse :: SF
  STrue :: ST
type SF = SBool 'False
type ST = SBool 'True
name :: SBool b -> String
name SFalse = "F"
name STrue = "T"
len :: FreeCat f a b -> Int
len Nil = 0
len (Cons _ r) = 1 + len r
data family R a b
data instance R [a] b = RL a b | RN deriving Functor
data instance R Int b = RI b
deriving instance (Eq a, Eq b) => Eq (R [a] b)
deriving instance (Show a, Show b) => Show (R [a] b)
deriving instance Show b => Show (R Int b)
deriving instance Functor (R Int)
type Nat f g = forall a. f a -> g a
app :: (forall q. Traversable q => Nat q []) -> Maybe Int -> [Int]
app f = f
type S = Int -> (forall a. a -> a) -> Int
newtype TS = TS S
useS :: TS -> S
useS (TS s) = s
type Cx a = () -> (Show a => a -> String)
shw :: Cx a
shw () = show
main = do
  print (name SFalse, name STrue, len (Cons (Left 1) (Cons (Right 'x') Nil)))
  print (fmap (+1) (RL 'a' 2), RL "x" 'c' == RL "x" 'c', RL 1 2 == RN)
  print (fmap (+1) (RI 2))
  print (app (foldr (:) []) (Just 3))
  print (useS (TS (\n f -> f n)) 4 id)
  putStrLn (shw () (Just 2))

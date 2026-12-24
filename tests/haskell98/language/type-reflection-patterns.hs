-- Type.Reflection: App, Fun and Con take a type apart; withTypeable.
{-# LANGUAGE GADTs, TypeApplications, ScopedTypeVariables, RankNTypes, PolyKinds, PatternSynonyms #-}
module Main where
import Type.Reflection
import Data.Dynamic (Dynamic, toDyn, fromDynamic)

data Dyn where Dyn :: TypeRep a -> a -> Dyn

mk :: Typeable a => a -> Dyn
mk x = Dyn typeRep x

apply :: Dyn -> Dyn -> Maybe Dyn
apply (Dyn (Fun a r) f) (Dyn t x)
  | Just HRefl <- eqTypeRep a t
  , Just HRefl <- eqTypeRep (typeRep @Int) r = Just (Dyn r (f x))
apply _ _ = Nothing

from :: forall a. Typeable a => Dyn -> Maybe a
from (Dyn t x) = case eqTypeRep t (typeRep @a) of
  Just HRefl -> Just x
  Nothing -> Nothing

describe :: TypeRep a -> String
describe (Fun a b) = "function from " ++ describe a ++ " to " ++ describe b
describe (App f x) = describe f ++ " of " ++ describe x
describe (Con c) = tyConName c

-- a list's elements, summed when they are Ints
sumIt :: forall a. TypeRep a -> a -> Maybe Int
sumIt (App l e) xs
  | Just HRefl <- eqTypeRep l (typeRep @[])
  , Just HRefl <- eqTypeRep e (typeRep @Int) = Just (sum xs)
sumIt t n
  | Just HRefl <- eqTypeRep t (typeRep @Int) = Just n
sumIt _ _ = Nothing

size :: forall a. Typeable a => a -> String
size _ = "a value of type " ++ show (typeRep @a)

main :: IO ()
main = do
  print ((apply (mk (+ (1 :: Int))) (mk (2 :: Int)) >>= from) :: Maybe Int)
  print ((apply (mk not) (mk (2 :: Int)) >>= from) :: Maybe Int)
  putStrLn (describe (typeRep @(Maybe Int -> Either Bool [Char])))
  print (sumIt typeRep [1, 2, 3 :: Int], sumIt typeRep "abc", sumIt typeRep (7 :: Int))
  print (withTypeable (typeRep @[Bool]) (size [True]))
  App m i <- pure (typeRep @(Maybe Int))
  print (m, i)
  print (App (typeRep @Maybe) (typeRep @Bool))
  print (Fun (typeRep @Int) (App (typeRep @[]) (typeRep @Char)))
  print (splitApps (typeRep @(Either Int Bool)))
  print (someTypeRep (Just 'x'), SomeTypeRep (typeRep @Int) == SomeTypeRep (typeOf (3 :: Int)))

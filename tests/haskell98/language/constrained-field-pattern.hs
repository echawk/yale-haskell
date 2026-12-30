{-# LANGUAGE ConstraintKinds, GADTs, RankNTypes, TypeOperators, KindSignatures #-}
module Main where
import Data.Kind (Constraint, Type)
data Dict (c :: Constraint) where Dict :: c => Dict c
newtype a :- b = Sub (a => Dict b)
infixr 9 :-
(\\) :: a => (b => r) -> (a :- b) -> r
r \\ Sub Dict = r
trans' :: (b :- c) -> (a :- b) -> a :- c
trans' f g = Sub (Dict \\ f \\ g)
ordList :: Ord a :- Ord [a]
ordList = Sub Dict
eqOrd :: Ord a :- Eq a
eqOrd = Sub Dict
sameList :: forall a. Ord a => [[a]] -> [[a]] -> Bool
sameList xs ys = (xs == ys) \\ trans' (eqOrd @[a]) (ordList @a)
-- a field that shows its argument's type, matched in a lambda and a case
data ShowPair a = ShowPair (Show a => (String, a)) Int
swap' :: Show a => ShowPair a -> (a, String)
swap' p = case p of { ShowPair (s, x) n | n > 0 -> (x, s ++ show n); ShowPair (_, x) _ -> (x, "none") }
main :: IO ()
main = do
  print (sameList ["ab"] ["ab"], sameList [[1 :: Int]] [[2]])
  let mk n = ShowPair (let y = 'c' in (show y, y)) n
  print (map swap' [mk 0, mk 3])

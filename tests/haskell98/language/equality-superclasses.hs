-- class (Elem c ~ Int) => C c says what Elem c is
{-# LANGUAGE TypeFamilies, FunctionalDependencies, FlexibleContexts, MultiParamTypeClasses, FlexibleInstances, UndecidableInstances, RankNTypes #-}
module Main (main) where
import Data.List (sort)
type family Elem c
type instance Elem [a] = a
class (Elem c ~ Int, Show c) => IntBag c where
  bag :: c -> [Elem c]
  size :: c -> Int
  size c = sum (bag c)
instance IntBag [Int] where bag = id
newtype W c = W c deriving Show
type instance Elem (W c) = Elem c
instance IntBag c => IntBag (W c) where
  bag (W c) = map (+1) (bag c)
  size (W c) = head (bag c) + size c

f :: IntBag c => c -> Int
f c = go (bag c)
  where go (x:xs) = x + 1 + go xs
        go []     = 0
f2 :: IntBag c => c -> [Int]
f2 = sort . bag
f3 :: (IntBag c, IntBag d) => c -> d -> Bool
f3 c d = bag c == bag d
f4 :: (forall c. IntBag c => c -> r) -> (r, r)
f4 k = (k [1,2::Int], k (W [3::Int]))
class (IntBag c, Monad m) => Two c m where two :: c -> m c
instance Two [Int] IO where two c = print (size c) >> return c
g :: Two c m => c -> m Int
g c = do { d <- two c; let { n = head (bag d) }; return (n * 2) }
class (Elem c ~ [e], Show e) => Nest c e | c -> e where nest :: c -> Elem c
instance Nest [String] Char where nest = concat
h :: Nest c e => c -> [e]
h c = reverse (nest c)
main = do
  print (f (W [1,2::Int]), f2 [3,1,2::Int], f3 [1::Int] (W [0::Int]))
  print (f4 f, size (W [5::Int]))
  g [4::Int] >>= print
  putStrLn (h ["ab","cd"])

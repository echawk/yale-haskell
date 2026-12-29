{-# LANGUAGE GADTs #-}
-- Derived instances of types with existential constructors and GADTs.
module Main where

data E a = forall b. Show b => E b a
         | forall c. (Ord c, Num c, Show c) => G { items :: [a], limit :: c }
         | N
deriving instance Show a => Show (E a)
deriving instance Functor E
deriving instance Foldable E
deriving instance Traversable E

data O a where
  O1 :: Ord a => a -> O a
  O2 :: O a
deriving instance Eq a => Eq (O a)
deriving instance Ord a => Ord (O a)

class (a ~ Int) => Foo a
instance Foo Int

-- a field is folded where its type is the constructor's own last variable
data A a where
  A1 :: Ord a            => a        -> A a
  A2 ::                     Int      -> A Int
  A3 :: b ~ Int          => b        -> A Int
  A4 :: a ~ Int          => Int      -> A a
  A5 :: a ~ Int          => a        -> A a
  A6 :: (a ~ b, b ~ Int) => Int -> b -> A a
  A7 :: Foo a            => Int -> a -> A a
deriving instance Foldable A

data HK f a where
  HK1 :: f a -> HK f (f a)
  HK2 :: f a -> HK f a
deriving instance Foldable f => Foldable (HK f)

main :: IO ()
main = do
  print [E 'x' 1, G [1, 2] 4, N]
  print (fmap (+ 1) (E 'x' 1))
  print (sum (G [1, 2] 4), length (E 'c' 2))
  mapM_ print (traverse (\x -> [x, x + 1]) (G [1, 2] 1))
  print (compare (O1 1) (O1 2), O1 'c' == O2, maximum [O1 1, O1 3, O2] == O2)
  print (map sum [A1 1, A2 2, A3 3, A4 4, A5 5, A6 6 60, A7 7 70])
  print (length (HK1 (Just 'a')), length (HK2 "ab"))

{-# LANGUAGE InstanceSigs, RankNTypes #-}
import qualified Data.Map as M
data Tree a = Leaf | Node (Tree a) a (Tree a)
type Name = String
newtype W a = W a
instance Functor Tree where
  fmap :: (a -> b) -> Tree a -> Tree b
  fmap _ Leaf = Leaf
  fmap f (Node l x r) = Node (fmap f l) (f x) (fmap f r)
instance Show a => Show (Tree a) where
  showsPrec :: Int -> Tree a -> ShowS
  showsPrec _ Leaf = showString "."
  showsPrec d (Node l x r) = showsPrec d l . shows x . showsPrec d r
  show :: Tree a -> [Char]
  show t = "<" ++ showsPrec 0 t (">" :: Name)
instance Foldable W where
  foldMap :: forall m b. Monoid m => (b -> m) -> W b -> m
  foldMap f (W x) = f x
  length :: t -> Int
  length _ = 1
instance Num a => Num (W a) where
  fromInteger :: Integer -> W a
  fromInteger = W . fromInteger
  W a + W b = W (a + b)
  (*) = undefined; abs = id; signum = id; negate = id
main :: IO ()
main = do
  print (fmap (+ 1) (Node Leaf 1 Leaf))
  print (length (W 'x'), sum (W 3 + 4))

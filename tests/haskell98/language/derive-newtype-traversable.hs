-- a newtype's Traversable is derived as a data type's is: traverse cannot
-- be coerced
module Main where
import Data.Functor.Compose
import Data.Foldable (toList)
newtype V n a = V [a] deriving (Eq, Ord, Show, Functor, Foldable, Traversable)
newtype W f a = W (f a) deriving (Functor, Foldable, Traversable)
newtype P a = P (Maybe (a, a)) deriving (Show, Functor, Foldable, Traversable)
newtype Nest a = Nest (Compose [] Maybe a) deriving (Functor, Foldable, Traversable)
main :: IO ()
main = do
  v <- traverse (\x -> print x >> pure (x * 2)) (V [1, 2, 3 :: Int])
  print (v, sum v, fmap show v)
  print (toList (W (Just 'x')), traverse (\x -> if x > 0 then Just x else Nothing) (V [1, 0 :: Int]))
  print (sequenceA (P (Just ([1, 2], [3 :: Int]))))
  print (length (Nest (Compose [Just 'a', Nothing, Just 'b'])))
  W r <- mapM pure (W [1, 2 :: Int])
  print r

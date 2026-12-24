-- Pattern variables bound to polymorphic parts of lists, tuples and Maybe.
{-# LANGUAGE ImpredicativeTypes, ScopedTypeVariables #-}
module Main where
import Data.Maybe
ids :: [forall a. a -> a]
ids = []
f :: Maybe (forall a. [a] -> [a]) -> Maybe ([Int], [Char])
f (Just g) = Just (g [3], g "hello")
f Nothing = Nothing
pick :: Bool -> (forall a. a -> a -> a)
pick b = if b then \x _ -> x else \_ y -> y
newtype Id' = Id' (forall a. a -> a)
poly :: [forall a. a -> a] -> (Int, Bool)
poly (h : _) = (h 1, h True)
poly [] = (0, False)
g :: (Int, forall a. a -> [a]) -> ([Int], String)
g (n, k) = (k n, k 'c')
main = do
  print (f (Just reverse), f Nothing, f (Just (take 2)))
  print (poly (id : ids), poly ids, length ((\x -> x) : ids))
  print (map (\(h :: forall a. a -> a) -> h 3) (id : ids))
  print (g (4, \x -> [x, x]), pick True 1 2)
  print (fst (poly (reverse [id, id])))

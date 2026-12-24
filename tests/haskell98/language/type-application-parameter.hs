-- TypeApplications on a parameter with a polymorphic type.
{-# LANGUAGE RankNTypes, TypeApplications, ScopedTypeVariables, AllowAmbiguousTypes #-}
module Main where
f :: (forall a. Show a => a -> String) -> String
f k = k @Int 3 ++ k @Bool True
g :: forall r. (forall a. (Bounded a, Show a) => a -> r) -> (r, r)
g k = (k @Bool minBound, k @Char 'x')
h :: (forall a b. Show a => a -> b -> String) -> String
h = \k -> k @_ @Bool 'c' False
newtype N = N (forall x. [x] -> Int)
n :: N -> Int
n (N q) = q @Char "abc" + q @Int [1]
main :: IO ()
main = do
  putStrLn (f show)
  print (g show)
  putStrLn (h (\a _ -> show a))
  print (n (N length))

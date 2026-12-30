{-# LANGUAGE TypeFamilies, UndecidableInstances #-}
-- Instances of a type family may overlap where they agree, and a closed
-- family's equations are tried in order.
module Main where

type family F a
type instance F [a] = Maybe a
type instance F [Int] = Maybe Int
type instance F (Maybe a) = a

type family H a b
type instance H Int b = b
type instance H a Int = Int

type family G a where
  G Int = Bool
  G [Char] = Int
  G [a] = a
  G a = Char

class C a where
  type T a
  type T a = Int
  data D a
  c :: a -> T a
  d :: a -> D a
instance C Int where { type T Int = Bool; data D Int = DI Int; c = even; d = DI }
instance C Bool where { data D Bool = DB; c = fromEnum; d _ = DB }
instance C [a] where { type T [a] = [a]; data D [a] = DL Int; c = id; d = DL . length }

f :: F [Int] -> F (Maybe Int)
f = maybe 0 id
h :: H Int Int -> H Bool Int
h = (+ 1)
g :: (G Int, G String, G [Bool], G Double) -> String
g (a, b, c, d) = show a ++ show b ++ show c ++ [d]

main :: IO ()
main = do
  print (f (Just 3), h 4)
  putStrLn (g (True, 5, False, 'x'))
  print (c (1 :: Int), c True, c "x")
  case (d (2 :: Int), d False, d "abc") of (DI a, DB, DL b) -> print (a, b)

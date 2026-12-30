{-# LANGUAGE TypeFamilies, ExplicitForAll #-}
-- an explicit forall in type and data instances
module Main where

type family Elem c
type instance forall a. Elem [a] = a

data family D a b
data instance forall a. D Int a = MkD Int a | NoD

type family G a where
  forall a. G (Maybe a) = a
  forall b. G b = b

firstOf :: [a] -> Elem [a]
firstOf = head

g :: G (Maybe Char) -> G Int -> String
g c n = replicate n c

d :: D Int Char -> Int
d (MkD n _) = n
d NoD = 0

main :: IO ()
main = do
  putStrLn [firstOf "xyz"]
  putStrLn (g 'c' 3)
  print (d (MkD 4 'c') + d NoD)

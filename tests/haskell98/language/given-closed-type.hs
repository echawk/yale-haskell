-- FlexibleContexts: a constraint at a type without variables, taken from the caller.
module Main where

class Foo a where op :: a -> Int

bar :: Foo Int => Int -> Int
bar x = op x + 7

two :: (Foo Int, Foo Bool) => Int
two = op True + op (3 :: Int)

instance Foo Int where op x = x + 1
instance Foo Bool where op x = if x then 10 else 20

main :: IO ()
main = print (bar 3, two)

-- An equality in a context whose left side has an arrow, F (a -> b) ~ t.
{-# LANGUAGE TypeFamilies, UnicodeSyntax #-}
module Main where
type family Un a
type instance Un Int = ()
type instance Un (a -> b) = (a, b)
f :: (Show a, Un a ~ (), Un (a -> b) ~ (a, b)) => a -> b -> String
f x _ = show x
class Tensor to where { type I to; unit :: to Int Int -> I to }
instance Tensor (->) where { type I (->) = (); unit _ = () }
g :: (Tensor (→), I (→) ~ ()) ⇒ Int → I (→)
g n = unit (+ n)
main :: IO ()
main = do
  putStrLn (f (3 :: Int) 'x')
  print (g 3)

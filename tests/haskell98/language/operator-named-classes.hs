{-# LANGUAGE TypeOperators, MultiParamTypeClasses, FlexibleInstances, FlexibleContexts, AllowAmbiguousTypes #-}
module Main where
infixr 4 :=>
class a :=> b where conv :: a -> b
class (Show a) => a ## b where comb :: a -> b -> String
instance Int :=> String where conv = show
instance Bool ## Int where comb a b = show a ++ show b
instance (Show a) => [a] ## Bool where comb a b = show a ++ show b
f :: (a ## Int) => a -> String
f x = comb x (3 :: Int)
g :: (a :=> String) => a -> String
g = ("<" ++) . conv
main = do
  putStrLn (f True)
  putStrLn (g (5 :: Int))
  putStrLn (comb "ab" True)

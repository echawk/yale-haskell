-- a quantified constraint in a constructor's context, given by a match
{-# LANGUAGE QuantifiedConstraints, GADTs, MultiParamTypeClasses, FlexibleInstances #-}
module Main where
import Data.Proxy
class HF s r a where { hf :: Proxy s -> r -> a -> String }
instance HF Int r a where hf _ _ _ = "int"
data Bar1 where
  Bar1 :: (forall r. HF s r Int) => Proxy s -> Bar1
f :: Bar1 -> String
f (Bar1 p) = hf p 'c' (1 :: Int) ++ hf p True (2 :: Int)
main = putStrLn (f (Bar1 (Proxy :: Proxy Int)))

-- Strict leaves a binding with a context lazy.
{-# LANGUAGE Strict, ImplicitParams #-}
module Main where
f :: Int -> Int
f x = g + h 2 where { g :: Int; g = x + 1; h y = y * g }
main = do { print (f 1); let { y :: Int; y = 3 }; print (y + a); print (let ?x = 2 in b) }
  where { a = 5; b :: (?x :: Int) => Int; b = ?x }

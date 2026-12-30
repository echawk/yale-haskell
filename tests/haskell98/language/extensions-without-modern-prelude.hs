{-# LANGUAGE ImplicitParams, RankNTypes, ApplicativeDo, GADTs, StaticPointers #-}
-- extensions whose classes are the modern Prelude's, without that Prelude
module Main where
import GHC.StaticPtr

f :: (?x :: Int) => Int
f = ?x + 1

g :: (a ~ Int) => a -> Int
g x = x + 1

h () = let ?y = 5 in \() -> ?y

main :: IO ()
main = do
  print (let ?x = 2 in f)
  do { x <- return 1; y <- return 2; print (x + y) }
  print (g 2, h () ())
  print (deRefStaticPtr (static 3 :: StaticPtr Int))

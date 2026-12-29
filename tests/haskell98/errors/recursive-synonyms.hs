-- Type synonyms defined by each other.
module Main where
type A = Maybe B
type B = [C]
type C = (A, Int)
main :: IO ()
main = print 1

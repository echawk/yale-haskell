-- lex takes symbols beyond ASCII into an operator's name.
module Main where

data Y = Int :☆ Int | Int :‿ Int | Int :+++ Int
  deriving (Show, Read, Eq, Ord)

main :: IO ()
main = do
  print (lex " :☆ 0", lex "←→x", lex "x→")
  let ys = [3 :☆ 0, 1 :‿ 2, 4 :+++ 5]
  print (map (\y -> read (show y) == y) ys)
  print ((reads (showsPrec 11 (3 :☆ 0) " rest") :: [(Y, String)]) == [(3 :☆ 0, " rest")])

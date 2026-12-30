-- ?x in functions without a signature
{-# LANGUAGE ImplicitParams #-}
module Main where
import Data.List
x () = (?wibble :: Int)
y () = x () + 1
z a = show a ++ ?sep ++ show (y ())
same a b = if a == b then ?eq else "no"
srt xs = sortBy ?cmp xs
main = do
  let ?wibble = 4
      ?sep = "-"
  print (y ())
  putStrLn (z 'c')
  let ?eq = "yes"
  putStrLn (same 1 1 ++ same 'a' 'b')
  let ?cmp = flip compare in print (srt [1,3,2])

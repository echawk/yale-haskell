module Main where
import Arr
import Wrapped

main :: IO ()
main = print (unW1 (li2 (,) (m1 (W1 (* 2))) (pu 'x')) 5)

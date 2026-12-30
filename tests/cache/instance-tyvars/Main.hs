module Main where
import Arr
import Wrapped

main :: IO ()
main = print (unW1 ((,) <$> W1 (* 2) <*> pure 'x') 5, unW8 (fmap show (W8 (ar not))) True)

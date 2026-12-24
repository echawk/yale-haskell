{-# LANGUAGE RebindableSyntax #-}
module Main where
import qualified Prelude as P
import Prelude (IO, Int, Integer, String, putStrLn, show, ($), (++))
newtype W a = W (a, [String])
return x = W (x, [])
W (a, w) >>= f = let W (b, w') = f a in W (b, w ++ w')
m >> k = m >>= \_ -> k
fail s = W (P.undefined, [s])
tell s = W ((), [s])
fromInteger :: Integer -> Int
fromInteger n = P.succ (P.fromInteger n)
main = let W (x, ws) = do { tell "a"; y <- return 5; tell (show y); P.Just z <- return (P.Just y); return z } in  putStrLn (show (x, ws)) 

-- Definitions less general than their signatures, in the signatures' names.
module Main where
f :: a -> b -> [a]
f x y = [x, y]
g :: Monad m => m a -> b -> m b
g m x = m
h :: Maybe b -> a -> b
h x _ = do { y <- x; y }
k :: a -> a
k x = 1
main :: IO ()
main = print 1
n :: (Monad monad, Eq elt) => elt -> monad elt -> monad Bool
n e m = do { x <- m; return (x < e) }
class Coll c where { ins :: elem -> c elem -> c elem }
instance Coll [] where { ins x ys = if x == x then ys else ys }

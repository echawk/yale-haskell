-- An update of a field that two types share: by its other fields, by a type
-- annotation, or by the inferred type.
{-# LANGUAGE DuplicateRecordFields #-}
data A = A { name :: String, n :: Int } deriving Show
data B = B { name :: String, m :: Bool } deriving Show
f :: A -> A
f a = a { name = "new", n = 2 }
g :: B -> B
g b = b { name = "x" , m = False }
main = do { print (f (A "a" 1)); print (g (B "b" True)); print ((A "q" 3) { name = "z", n = 9 }) }

-- blocks with nothing in them, and the declaration after
{-# LANGUAGE TypeFamilies #-}
module Main where
type family T a where
f :: Int -> Int
f x = x
main = print (f 1)

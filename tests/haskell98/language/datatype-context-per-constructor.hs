-- A constructor has the part of the datatype context that is on variables of
-- its fields: Empty and Fn need no Eq a.
{-# LANGUAGE DatatypeContexts #-}
module Main where
data Eq a => Box a = Empty | Full a | Fn (Int -> Int)
isEmpty :: Box b -> Bool
isEmpty x = True
size (Fn f) = f 1
size _ = 0
main = print (isEmpty (Empty :: Box (Int -> Int)), isEmpty (Fn id :: Box (Int -> Int)), size (Empty :: Box (Int -> Int)))

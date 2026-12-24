-- a Typeable superclass's dictionary at T a holds a's: typeOf through a
-- class with the superclass, and Data's generic traversals of lists.
{-# LANGUAGE ScopedTypeVariables #-}
module Main where
import Data.Typeable
class Typeable a => C a where { nm :: a -> String; nm x = show (typeOf x) }
instance C Int
instance C a => C [a]
instance (C a, C b) => C (a, b)
instance C a => C (Maybe a) where nm x = "M" ++ show (typeOf x)
newtype W f = W (f Int)
f :: C a => a -> String
f x = show (typeOf x)
g :: C a => a -> String
g x = show (typeOf [x])
main = print (nm [1::Int], f [1::Int], f (1::Int,[2::Int]), nm (Just [1::Int]), g [1::Int], f (Just (1::Int)))

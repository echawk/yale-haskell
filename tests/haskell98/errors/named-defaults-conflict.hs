{-# LANGUAGE NamedDefaults #-}
-- The classes' lists give different types: none is chosen.
import Data.Foldable (toList)

default Foldable (Maybe, [])
default Functor ([], Maybe)

main :: IO ()
main = print (toList (pure 21))

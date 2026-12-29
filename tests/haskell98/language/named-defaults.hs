{-# LANGUAGE NamedDefaults #-}
import Data.Foldable (toList)

class C a where c :: a -> String
instance C Int where c _ = "int"
instance C Bool where c _ = "bool"
instance C Integer where c _ = "integer"

default C (Bool)
default Foldable ([], Maybe)
default Functor ([], Maybe)

main :: IO ()
main = do
  putStrLn (c (3 :: Int))
  putStrLn (c (3 :: Integer))
  putStrLn (c undefined)
  print (toList (pure 21))        -- type constructors
  print (f (read "5"))            -- Num's own list still holds
 where f x = x + 1

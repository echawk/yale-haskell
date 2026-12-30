{-# LANGUAGE MagicHash, PolyKinds, KindSignatures, FlexibleInstances, TypeFamilies, UndecidableInstances #-}
-- instance a ~ T => C a: an unknown type in C is T; and a literal with #s
-- has the type they say
module Main where
import GHC.Exts

class S a where s :: a -> String
instance (a ~ Int) => S a where s x = "Int " ++ show (x + 1)

class P a where p :: a -> String
instance (a ~ [b], Show b) => P (Maybe a) where p = show

class T (a :: TYPE r) where t :: a -> String
instance T Int# where t _ = "Int"
instance T Float# where t _ = "Float"
instance T Double# where t _ = "Double"

main :: IO ()
main = do
  putStrLn (s (read "3"))
  putStrLn (s 3)
  let n = read "4" in putStrLn (s n)
  putStrLn (p (Just "x"))
  putStrLn (t 3# ++ t -3# ++ t 3.0# ++ t 3.0##)
  print (I# (3# +# 4#), D# (2.5## *## 2.0##))

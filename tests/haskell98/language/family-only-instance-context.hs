{-# LANGUAGE DataKinds, TypeFamilies, AllowAmbiguousTypes, UndecidableInstances #-}
module Main where
import Data.Kind
class Fmt (fs :: [Type]) where { type Fun fs; fmt :: String -> [String] -> Fun fs }
instance Fmt '[] where { type Fun '[] = String; fmt acc ps = acc ++ concat ps }
instance (Show a, Fmt fs) => Fmt (a ': fs) where
  type Fun (a ': fs) = a -> Fun fs
  fmt acc (p : ps) a = fmt @fs (acc ++ p ++ show a) ps
  fmt acc [] a = fmt @fs (acc ++ show a) []
main = do
  let s = fmt @'[Int, Bool] "" ["n=", " b=", "."] 3 True
  putStrLn s
  putStrLn (fmt @'[Int, Bool] "" ["n=", " b=", "."] 3 True)

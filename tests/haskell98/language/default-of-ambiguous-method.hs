{-# LANGUAGE DefaultSignatures, AllowAmbiguousTypes, DeriveAnyClass, DerivingStrategies, FunctionalDependencies #-}
-- an instance takes the class's default of a method whose type does not
-- say what the instance is
module Main where
import GHC.Generics
import Data.Kind (Type)
import Data.Proxy
class H a where
  h :: Int
  default h :: G (Rep a) => Int
  h = g @(Rep a)
  name :: String
  name = "size " ++ show (h @a)
class G (f :: Type -> Type) where g :: Int
instance G f => G (M1 i m f) where g = g @f
instance (G f, G k) => G (f :*: k) where g = g @f + g @k
instance (G f, G k) => G (f :+: k) where g = max (g @f) (g @k)
instance G U1 where g = 0
instance H a => G (K1 i a) where g = 1 + h @a
data P = P Int Bool | N deriving stock Generic
instance H P
data Q a = Q a a deriving stock Generic
instance H a => H (Q a)
data Rr = Rr deriving stock Generic deriving anyclass H
instance H Int where h = 10
instance H Bool where { h = 20; name = "bool" }
class K a b where { k :: a -> Int; k _ = l @a @b + 1; l :: Int; l = 5 }
instance K Int b
instance K Bool Char where l = 7
class Def f where { size :: Proxy f -> Int; size _ = width @f; width :: Int; width = 1 }
instance Def Maybe
instance Def [] where width = 2
main :: IO ()
main = do
  print (h @P, h @(Q P), h @Rr, h @(Q (Q Bool)))
  putStrLn (name @P); putStrLn (name @Bool); putStrLn (name @(Q Int))
  print (k @Int @Char 1, k @Bool @Char True, l @Int @Bool)
  print (size (Proxy @Maybe), size (Proxy @[]))

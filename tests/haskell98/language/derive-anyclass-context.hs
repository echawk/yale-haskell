-- DeriveAnyClass: a type with parameters gets the context its class's defaults need.
{-# LANGUAGE DeriveAnyClass, DefaultSignatures, DerivingStrategies, UndecidableInstances #-}
module Main where
import GHC.Generics
class Describe a where
  describe :: a -> String
  default describe :: (Generic a, GDescribe (Rep a)) => a -> String
  describe = gdescribe . from
class GDescribe f where gdescribe :: f p -> String
instance GDescribe U1 where gdescribe _ = ""
instance Describe c => GDescribe (K1 i c) where gdescribe (K1 x) = describe x
instance (GDescribe f, GDescribe g) => GDescribe (f :+: g) where
  gdescribe (L1 x) = gdescribe x
  gdescribe (R1 x) = gdescribe x
instance (GDescribe f, GDescribe g) => GDescribe (f :*: g) where
  gdescribe (x :*: y) = gdescribe x ++ " " ++ gdescribe y
instance GDescribe f => GDescribe (D1 c f) where gdescribe (M1 x) = gdescribe x
instance (Constructor c, GDescribe f) => GDescribe (C1 c f) where gdescribe m@(M1 x) = "(" ++ conName m ++ " " ++ gdescribe x ++ ")"
instance GDescribe f => GDescribe (S1 c f) where gdescribe (M1 x) = gdescribe x
instance Describe Int where describe = show
instance Describe Bool where describe = show
data Pair a b = Pair a b | None deriving (Generic, Describe)
data Tree a = Leaf | Node (Tree a) a (Tree a)
  deriving stock (Generic, Show)
  deriving anyclass Describe
newtype Box f = Box (f Int) deriving stock Generic
deriving anyclass instance Describe (f Int) => Describe (Box f)
main :: IO ()
main = do
  putStrLn (describe (Pair (1 :: Int) True))
  putStrLn (describe (Node Leaf (Pair (1 :: Int) (2 :: Int)) (Node Leaf None Leaf)))
  putStrLn (describe (Box (Pair True 3)))

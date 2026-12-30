-- several derived instances of one type, at different arguments
{-# LANGUAGE StandaloneDeriving, FlexibleInstances, FlexibleContexts, UndecidableInstances, DeriveDataTypeable, GADTs #-}
module Main where
import Data.Data
data Foo f = Foo (f Bool) (f Int)
deriving instance Show (Foo [])
deriving instance Show (Foo Maybe)
deriving instance Eq (Foo [])
deriving instance Eq (Foo Maybe)
deriving instance Data (Foo [])
deriving instance Data (Foo Maybe)
data S a = MkS | MkT
deriving instance Enum (S Int)
deriving instance Enum (S Bool)
deriving instance Eq (S Int)
deriving instance Show a => Show (S a)
data P a b = P a b
deriving instance Show b => Show (P Int b)
deriving instance (Show b, Eq b) => Show (P [Int] b)
data Bar a b where { Bar1 :: b -> Bar Int b; Bar2 :: Bool -> b -> Bar Bool b }
deriving instance Functor (Bar Int)
deriving instance Functor (Bar Bool)
deriving instance Show b => Show (Bar Int b)
main = do
  print (Foo [True] [1], Foo (Just False) Nothing)
  print (Foo [True] [1] == Foo [True] [1], Foo (Just False) Nothing == Foo Nothing Nothing)
  print (toConstr (Foo [True] [1]), gmapQ (const ()) (Foo (Just True) (Just 2)))
  print (fromEnum (MkT :: S Int), toEnum 0 :: S Bool)
  print (MkS == (MkS :: S Int), MkT :: S Char)
  print (P (1 :: Int) 'c', P [1 :: Int] True)
  print (fmap (+1) (Bar1 3))
  case fmap (+1) (Bar2 True 3) of Bar2 b n -> print (b, n)

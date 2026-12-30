-- Data for a type's fixpoint
{-# LANGUAGE StandaloneDeriving, FlexibleContexts, UndecidableInstances, DeriveDataTypeable #-}
module Main where
import Data.Data
data Fix f = Fix (f (Fix f))
deriving instance Show (f (Fix f)) => Show (Fix f)
deriving instance (Typeable f, Data (f (Fix f))) => Data (Fix f)
data L a r = N | C a r deriving (Show, Data, Functor)
data Foo f = Foo (f Bool) (f Int)
deriving instance Data (Foo [])
size :: Data a => a -> Int
size x = 1 + sum (gmapQ size x)
main = do
  let v = Fix (C 'a' (Fix (C 'b' (Fix N))))
  print v
  print (size v, toConstr v, dataTypeOf v)
  print (size (Foo [True] [1,2]))

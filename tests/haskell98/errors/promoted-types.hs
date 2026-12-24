{-# LANGUAGE DataKinds, ConstraintKinds, KindSignatures, GADTs #-}
module Main where
import Data.Kind (Constraint, Type)
import GHC.TypeLits (Symbol, Nat)
import Data.Proxy (Proxy(Proxy))
data Dict (c :: Constraint) where Dict :: c => Dict c
one :: Proxy '[Int, Bool]
one = Proxy
two :: Proxy ('[] :: [Type])
two = one
three :: Proxy 42
three = Proxy
four :: Proxy "ab"
four = three
five :: Dict (Show Int)
five = Dict
six :: Dict (Eq Int)
six = five
main :: IO ()
main = return ()

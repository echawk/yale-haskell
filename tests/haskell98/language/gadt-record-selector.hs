{-# LANGUAGE GADTs, DataKinds #-}
import GHC.Records
data W a where { MkW :: { woo :: a } -> W [a] }
f :: W [Bool] -> Bool
f w = getField @"woo" w
main = print (f (MkW True)) >> print (woo (MkW 'c'))

-- a splice's quotes may name the local variables around it, and reify
-- resolves a declaration's names.
{-# LANGUAGE TemplateHaskell #-}
module Main where
import Language.Haskell.TH
import LocalGen
f x = $(twice [| x |])
g last = $(twice [| last + 1 |])
h xs = [ $(twice [| y |]) | y@(_) <- xs ]
data P = Int :*: Bool | forall a. Show a => E a | R { r1 :: !Int }
class K a where { k1 :: a -> Int; k2 :: Show b => b -> a -> [b] }
$(return [])
isInt :: String
isInt = $(do { TyConI (DataD _ _ _ _ cs _) <- reify ''P; stringE (concatMap conS cs) })
main = do
  print (f 3, g 4, h [1,2])
  let z = "q" in print $(twice [| z ++ "w" |])
  print (let id = 5 in $(varE 'id))
  putStrLn isInt
  putStrLn $(do { ClassI (ClassD _ n _ _ ds) _ <- reify ''K; stringE (concatMap sigS ds) })

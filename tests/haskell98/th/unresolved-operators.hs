{-# LANGUAGE NoStarIsType, TemplateHaskell #-}
module Main where
import qualified TypeOperatorsTH as T
import TypeOperatorsTH hiding (twice)
import Language.Haskell.TH
x :: $((int .+ int) .* int)
x = 1 `Plus` (1 `Times` 1)
y :: $(int .* (int .+ int))
y = (1 `Times` 1) `Plus` 1
z :: $(infixT int (mkName "+") (infixT int (mkName "+") int))
z = 1 `Plus` (1 `Plus` 1)
main :: IO ()
main = do
  print x
  print y
  print z
  print $(uInfixE (uInfixE n (conE '(:+:)) n) (conE '(:*:)) n)
  print $(uInfixE (infixE (Just n) (conE '(:+:)) (Just n)) (conE '(:*:)) n)
  t <- [t| Int * Int + Int |]
  print (case t of { AppT (AppT (ConT o) _) _ -> nameBase o; _ -> "?" })
  p <- [p| a :+: (b :*: N) |]
  print (case p of { InfixP (VarP _) o _ -> nameBase o; _ -> "?" })
  print $(do { Just f <- lookupValueName "T.twice"; appE (varE f) [| 'c' |] })
  print $(do { Just s <- lookupTypeName "String"; sigE [| "s" |] (conT s) })
  helper >>= print

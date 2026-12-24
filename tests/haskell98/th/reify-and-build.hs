{-# LANGUAGE TemplateHaskell #-}
module Main where
import Language.Haskell.TH
import Language.Haskell.TH.Syntax
import Data.List (intercalate)
infixr 5 :+++
data E = Int :+++ E | Nil' deriving Show
infixl 6 |>
(|>) :: Int -> Int -> Int
a |> b = a * 10 + b
$(return [])
do { n <- newName "x"; return [FunD (mkName "idd") [Clause [VarP n] (NormalB (VarE n)) []]] }
data T a b = T1 a | T2 { tb :: b, ti :: Int }
$(return [])
-- generic show of constructor names and arity
conInfo :: Name -> Q Exp
conInfo n = [| n' |] where n' = nameBase n
main :: IO ()
main = do
  print $(do { Just (Fixity p d) <- reifyFixity '(|>); lift (p, show d) })
  print $(do { Just (Fixity p d) <- reifyFixity '(:+++); lift (p, show d) })
  print (idd 3)
  print (1 |> 2 |> 3)
  print $(do TyConI (DataD _ nm tvs _ cons _) <- reify ''T
             let f (NormalC c as) = (nameBase c, length as)
                 f (RecC c as) = (nameBase c, length as)
                 f _ = error "?"
             lift (nameBase nm, length tvs, map f cons))
  print $(do loc <- location; lift (loc_module loc))
  print $(recover [| "recovered" |] (fail "no"))
  $(doE [bindS (varP (mkName "q")) [| return 5 |], noBindS [| print q |]])
  print $(lamCaseE [match (litP (integerL 1)) (normalB [| "one" |]) [], match wildP (normalB [| "many" |]) []] `appE` [| 1 :: Int |])
  print $(letE [sigD (mkName "h") [t| Int -> Int |], funD (mkName "h") [clause [varP (mkName "z")] (guardedB [normalGE [| z > 0 |] [| z |], normalGE [| otherwise |] [| negate z |]]) []]] [| h (-4) |])

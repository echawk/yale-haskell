{-# LANGUAGE TemplateHaskell #-}
module LocalGen where
import Language.Haskell.TH
twice :: Q Exp -> Q Exp
twice e = [| ($e, $e) |]
conS :: Con -> String
conS (NormalC n ts) = nameBase n ++ concatMap (ty . snd) ts ++ ";"
conS (InfixC (_,a) n (_,b)) = ty a ++ nameBase n ++ ty b ++ ";"
conS (RecC n fs) = nameBase n ++ concat [ nameBase f ++ show b ++ ty t | (f,b,t) <- fs ] ++ ";"
conS (ForallC vs cx c) = "forall " ++ show (length vs) ++ concatMap ty cx ++ conS c
conS _ = "?"
ty :: Type -> String
ty (ConT n) | n == ''Int = " <Int>" | n == ''Bool = " <Bool>" | n == ''Show = " <Show>" | otherwise = " " ++ nameBase n
ty (AppT a b) = "(" ++ ty a ++ ty b ++ ")"
ty (VarT _) = " v"
ty ArrowT = " ->"
ty ListT = " []"
ty (ForallT vs cx t) = " forall" ++ show (length vs) ++ concatMap ty cx ++ "." ++ ty t
ty _ = " ?"
sigS (SigD n t) = nameBase n ++ "::" ++ ty t ++ ";"
sigS _ = ""

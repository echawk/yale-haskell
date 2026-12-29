module ReifyKind (kind) where

import Language.Haskell.TH

-- a type's shape, without its variables' names
kind :: Type -> String
kind (ForallT _ c t) = "[" ++ concatMap kind c ++ "]" ++ kind t
kind (AppT (AppT ArrowT a) b) = "(" ++ kind a ++ " -> " ++ kind b ++ ")"
kind (AppT f a) = kind f ++ "<" ++ kind a ++ ">"
kind (ConT n) = nameBase n
kind (VarT _) = "v"
kind ListT = "List"
kind _ = "?"

module FamilyShape where
import Language.Haskell.TH
-- names without their numbers, and no kinds: what GHC and Yale Haskell share
shape :: Info -> String
shape i = case i of
    FamilyI (OpenTypeFamilyD (TypeFamilyHead n vs _ _)) is -> "open " ++ nameBase n ++ show (length vs) ++ concatMap inst (order is)
    FamilyI (ClosedTypeFamilyD (TypeFamilyHead n vs _ _) es) [] -> "closed " ++ nameBase n ++ show (length vs) ++ concatMap (inst . TySynInstD) es
    FamilyI (DataFamilyD n vs _) is -> "data " ++ nameBase n ++ show (length vs) ++ concatMap inst (order is)
    _ -> "other"
  where
    order is = [d | d <- is, isInt d] ++ [d | d <- is, not (isInt d)]
    isInt d = case d of { TySynInstD (TySynEqn _ (AppT _ (ConT _)) _) -> True; DataInstD {} -> True; _ -> False }
    inst d = "; " ++ case d of
      TySynInstD (TySynEqn _ l r) -> ty l ++ " = " ++ ty r
      DataInstD _ _ l _ cs _ -> ty l ++ " = " ++ unwords [nameBase c ++ show (length fs) | NormalC c fs <- cs]
      NewtypeInstD _ _ l _ (NormalC c fs) _ -> "new " ++ ty l ++ " = " ++ nameBase c ++ show (length fs)
      _ -> "?"
    ty t = case t of { AppT f x -> ty f ++ "(" ++ ty x ++ ")"; ConT n -> nameBase n; ListT -> "[]"; VarT n -> takeWhile (/= '_') (nameBase n); _ -> "?" }

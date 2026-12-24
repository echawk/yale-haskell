{-# LANGUAGE TemplateHaskell #-}
module EnumTH where
import Language.Haskell.TH
import Control.Monad
class AllOf a where allOf :: [a]
class MyShow a where myShow :: a -> String
instance MyShow Int where myShow = show
instance MyShow Char where myShow c = [c]
deriveEnum :: Name -> Q [Dec]
deriveEnum t = do
  TyConI (DataD _ _ _ _ cs _) <- reify t
  let ns = [ n | NormalC n [] <- cs ]
  i1 <- [d| instance AllOf $(conT t) where allOf = $(listE (map conE ns)) |]
  i2 <- instanceD (return []) (appT (conT ''Show) (conT t)) [funD 'show [clause [conP n []] (normalB (stringE (nameBase n))) [] | n <- ns]]
  return (i2 : i1)
genShow :: Name -> Q [Dec]
genShow t = do
  TyConI (DataD _ _ tvs _ cs _) <- reify t
  let vs = [ case tv of { PlainTV v _ -> v; KindedTV v _ _ -> v } | tv <- tvs ]
      ctx = [ [t| MyShow $(varT v) |] | v <- vs ]
      hd = foldl appT (conT t) (map varT vs)
  d <- instanceD (cxt ctx) [t| MyShow $hd |] [funD 'myShow [ do { xs <- replicateM (length as) (newName "x"); clause [conP c (map varP xs)] (normalB [| $(stringE (nameBase c)) ++ concatMap (' ':) $(listE [ [| myShow $(varE x) |] | x <- xs ]) |]) [] } | NormalC c as <- cs ]]
  return [d]
tupSum :: Int -> Q Exp
tupSum n = do { xs <- replicateM n (newName "x"); [| $(lamE [tupP (map varP xs)] (foldr1 (\a b -> [| $a + $b |]) (map varE xs))) $(tupE [litE (integerL (fromIntegral i)) | i <- [1..n]]) |] }
mkSel :: Int -> Int -> Q [Dec]
mkSel i n = do { x <- newName "x"; d <- funD (mkName ("sel_" ++ show i ++ "_" ++ show n)) [clause [tupP [if j == i then varP x else wildP | j <- [1..n]]] (normalB (varE x)) []]; return [d] }

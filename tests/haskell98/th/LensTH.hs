{-# LANGUAGE TemplateHaskell, RankNTypes #-}
module LensTH where
import Language.Haskell.TH
import Data.Functor.Identity
import Data.Functor.Const
type Lens s a = forall f. Functor f => (a -> f a) -> s -> f s
view' :: Lens s a -> s -> a
view' l = getConst . l Const
over' :: Lens s a -> (a -> a) -> s -> s
over' l f = runIdentity . l (Identity . f)
makeLenses' :: Name -> Q [Dec]
makeLenses' t = do
  TyConI (DataD _ _ _ _ [RecC _ fs] _) <- reify t
  concat <$> mapM one fs
 where
  one (f, _, ty) = do
    let nm = mkName (drop 1 (nameBase f))
    g <- newName "g"; s <- newName "s"; v <- newName "v"
    sig <- sigD nm [t| Lens $(conT t) $(return ty) |]
    d <- funD nm [clause [varP g, varP s] (normalB [| fmap $(lamE [varP v] (recUpdE (varE s) [return (f, VarE v)])) ($(varE g) ($(varE f) $(varE s))) |]) []]
    return [sig, d]
descr :: Name -> Q Exp
descr n = reify n >>= \i -> stringE $ case i of
  TyConI (DataD _ nm tvs _ cs ds) -> nameBase nm ++ " " ++ show (length tvs) ++ " " ++ unwords [ nameBase c ++ show (length a) | NormalC c a <- cs ] ++ show (length cs)
  ClassI (ClassD _ nm _ _ ds) insts -> nameBase nm ++ " " ++ show (not (null insts))
  _ -> "other"

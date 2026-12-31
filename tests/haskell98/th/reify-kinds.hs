{-# LANGUAGE TemplateHaskell, GADTs, ExistentialQuantification, RankNTypes #-}
-- The kinds of type variables in what reify gives, of the module's own
-- types and of imported ones; module names left out.
module Main where
import Language.Haskell.TH
import Data.Functor.Compose
import Control.Monad.State

newtype Fix f = Fix (f (Fix f))
data Free f a = Pure a | Free (f (Free f a))
data Hide a = Shown a | forall b. Show b => Hide b (Maybe a)
data G a where { GI :: Int -> G Int; GP :: G a -> G b -> G (a, b) }
type S a b = Either a [b]
class C f where { cm :: f a -> Int; cn :: a -> f a }
class D a where dm :: a -> b -> a

$(return [])

main :: IO ()
main = do
  mapM_ putStrLn $(do
    let kind k = case k of
          StarT -> "*"
          AppT (AppT ArrowT a) b -> "(" ++ kind a ++ " -> " ++ kind b ++ ")"
          _ -> "?"
        binder b = case b of { KindedTV n _ k -> nameBase n ++ " :: " ++ kind k; PlainTV n _ -> nameBase n }
        con c = case c of
          ForallC vs _ c' -> " forall" ++ concatMap ((' ' :) . binder) vs ++ con c'
          _ -> ""
        ty t = case t of
          ForallT vs _ t' -> "forall " ++ concatMap ((++ "; ") . binder) vs ++ ty t'
          AppT (AppT (AppT MulArrowT _) _) b -> "%1 -> " ++ ty b
          AppT (AppT ArrowT _) b -> "-> " ++ ty b
          _ -> "."
        info i = case i of
          TyConI (DataD _ n vs _ cs _) -> unwords (nameBase n : map binder vs) ++ concatMap con cs
          TyConI (NewtypeD _ n vs _ c _) -> unwords (nameBase n : map binder vs) ++ con c
          TyConI (TySynD n vs _) -> unwords (nameBase n : map binder vs)
          ClassI (ClassD _ n vs _ ds) _ -> unwords (nameBase n : map binder vs) ++ concat [" " ++ nameBase m ++ " " ++ ty t | SigD m t <- ds]
          ClassOpI n t _ -> nameBase n ++ " " ++ ty t
          DataConI n t _ -> nameBase n ++ " " ++ ty t
          VarI n t _ -> nameBase n ++ " " ++ ty t
          _ -> "other"
    is <- mapM reify [''Fix, ''Free, ''Hide, ''G, ''S, ''C, ''D, ''Maybe, ''Either, ''StateT, 'cm, 'Fix, 'Just, 'GP, 'Hide, 'map]
    listE (map (stringE . info) is))
  -- (the type, not its constructor)
  putStrLn $(do { i <- reify ''Compose; stringE (case i of { TyConI _ -> "a type"; _ -> "no type" }) })
  putStrLn $(do { t <- reifyType ''StateT; stringE (pprint t) })

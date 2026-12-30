{-# LANGUAGE TemplateHaskell, TypeFamilies, FunctionalDependencies, FlexibleInstances, UndecidableInstances, ConstraintKinds, DeriveAnyClass, DerivingStrategies #-}
module Main where
import Language.Haskell.TH
import Language.Haskell.TH.Syntax
class C a
instance C Int
instance C [Char]
instance C (Maybe a)
instance C (a, a)
instance C (a -> Bool)
class M a b
instance M Int b
instance M [a] a
instance M Bool Char
class Any' a
instance Any' a
type D a = C a
type S = [Char]
type P a = (a, a)
type family F a
type instance F Int = Bool
type instance F [a] = a
data T1 = T1 deriving (Show, Eq)
class E a
data T2 = T2 deriving stock Show deriving anyclass E
data family DF a
data instance DF Int = DI
newtype instance DF [a] = DL a
type family Cl a where { Cl Int = Bool; Cl a = Char }
$(return [])
main = do
  let row n b = putStrLn (n ++ " " ++ show b)
  row "C" $(do
    a <- newName "a"; b <- newName "b"
    let v = VarT a; w = VarT b; l = AppT ListT; int = ConT ''Int; bool = ConT ''Bool
        ap2 f x y = AppT (AppT f x) y
    bs <- mapM (isInstance ''C . pure) [int, bool, l (ConT ''Char), l int, l v, ConT ''String, ConT ''S, AppT (ConT ''Maybe) int, v, ap2 (TupleT 2) int bool, ap2 (TupleT 2) int int, ap2 (TupleT 2) int w, AppT (ConT ''P) int, ap2 ArrowT int bool, ap2 ArrowT int int, AppT v int, SigT int StarT]
    lift bs)
  row "D" $(do { x <- isInstance ''D [ConT ''Int]; y <- isInstance ''D [ConT ''Bool]; lift (x, y) })
  row "M" $(do
    a <- newName "a"
    let int = ConT ''Int; bool = ConT ''Bool; char = ConT ''Char
    bs <- mapM (isInstance ''M) [[int, bool], [bool, char], [bool, int], [AppT ListT int, int], [AppT ListT int, bool], [VarT a, char], [AppT ListT (VarT a), VarT a]]
    lift bs)
  row "Any" $(isInstance ''Any' [ConT ''Int] >>= lift)
  row "Show" $(do { x <- isInstance ''Show [AppT ListT (ConT ''Int)]; y <- isInstance ''Show [AppT (AppT ArrowT (ConT ''Int)) (ConT ''Int)]; z <- isInstance ''Show [AppT (ConT ''Maybe) (AppT (AppT ArrowT (ConT ''Int)) (ConT ''Int))]; lift (x, y, z) })
  row "Monad" $(do { x <- isInstance ''Monad [ConT ''Maybe]; y <- isInstance ''Monad [AppT (ConT ''Either) (ConT ''Int)]; z <- isInstance ''Monad [AppT (TupleT 2) (ConT ''Int)]; w <- isInstance ''Functor [AppT ArrowT (ConT ''Int)]; lift (x, y, z, w) })
  row "own" $(do { x <- isInstance ''Show [ConT ''T1]; y <- isInstance ''Ord [ConT ''T1]; lift (x, y) })
  row "counts" $(do
    a <- newName "a"
    ns <- mapM (\(c, ts) -> length <$> reifyInstances c ts) [(''C, [VarT a]), (''M, [VarT a, ConT ''Char]), (''F, [ConT ''Int]), (''F, [ConT ''Bool]), (''F, [VarT a]), (''DF, [ConT ''Int]), (''DF, [VarT a])]
    lift ns)
  row "E" $(do { x <- isInstance ''E [ConT ''T2]; y <- isInstance ''E [ConT ''T1]; lift (x, y) })

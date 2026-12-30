-- a type checker into typed terms, their types a family's
{-# LANGUAGE GADTs, DataKinds, KindSignatures, RankNTypes, TypeFamilies, PolyKinds, StandaloneKindSignatures, ScopedTypeVariables, TypeApplications #-}
module Main where
import Data.Kind
import Data.Type.Equality
data Ty = TInt | TBool | Ty :-> Ty
infixr 5 :->
data STy :: Ty -> Type where
  SInt :: STy 'TInt
  SBool :: STy 'TBool
  (:~>) :: STy a -> STy b -> STy (a ':-> b)
type family Den (t :: Ty) :: Type where { Den 'TInt = Int; Den 'TBool = Bool; Den (a ':-> b) = Den a -> Den b }
data Elem (xs :: [k]) (x :: k) where { EZ :: Elem (x ': xs) x; ES :: Elem xs x -> Elem (y ': xs) x }
data Tm (g :: [Ty]) (t :: Ty) where
  Var :: Elem g t -> Tm g t
  Lam :: STy a -> Tm (a ': g) b -> Tm g (a ':-> b)
  App :: Tm g (a ':-> b) -> Tm g a -> Tm g b
  Lit :: Int -> Tm g 'TInt
  Plus :: Tm g 'TInt -> Tm g 'TInt -> Tm g 'TInt
  If :: Tm g 'TBool -> Tm g t -> Tm g t -> Tm g t
  Leq :: Tm g 'TInt -> Tm g 'TInt -> Tm g 'TBool
data Env (g :: [Ty]) where { E :: Env '[]; (:<) :: Den t -> Env g -> Env (t ': g) }
look :: Elem g t -> Env g -> Den t
look EZ (x :< _) = x
look (ES i) (_ :< r) = look i r
ev :: Env g -> Tm g t -> Den t
ev g (Var i) = look i g
ev g (Lam _ b) = \x -> ev (x :< g) b
ev g (App f a) = ev g f (ev g a)
ev _ (Lit n) = n
ev g (Plus a b) = ev g a + ev g b
ev g (If c a b) = if ev g c then ev g a else ev g b
ev g (Leq a b) = ev g a <= ev g b
eqTy :: STy a -> STy b -> Maybe (a :~: b)
eqTy SInt SInt = Just Refl
eqTy SBool SBool = Just Refl
eqTy (a :~> b) (c :~> d) = do { Refl <- eqTy a c; Refl <- eqTy b d; Just Refl }
eqTy _ _ = Nothing
data U = UV Int | UL Uy U | UA U U | UN Int | UP U U
data Uy = UI | UB | Uy :=> Uy
data SomeTy = forall t. SomeTy (STy t)
data SomeTm g = forall t. SomeTm (STy t) (Tm g t)
data SomeVar g = forall t. SomeVar (STy t) (Elem g t)
data Ctx (g :: [Ty]) where { CN :: Ctx '[]; CC :: STy t -> Ctx g -> Ctx (t ': g) }
ty :: Uy -> SomeTy
ty UI = SomeTy SInt
ty UB = SomeTy SBool
ty (a :=> b) = case (ty a, ty b) of (SomeTy a', SomeTy b') -> SomeTy (a' :~> b')
var :: Int -> Ctx g -> Maybe (SomeVar g)
var _ CN = Nothing
var 0 (CC t _) = Just (SomeVar t EZ)
var n (CC _ g) = do { SomeVar t i <- var (n-1) g; Just (SomeVar t (ES i)) }
check :: Ctx g -> U -> Maybe (SomeTm g)
check g (UV n) = do { SomeVar t i <- var n g; pure (SomeTm t (Var i)) }
check g (UL t b) = case ty t of SomeTy t' -> do { SomeTm r b' <- check (CC t' g) b; pure (SomeTm (t' :~> r) (Lam t' b')) }
check g (UA f a) = do
  SomeTm tf f' <- check g f
  SomeTm ta a' <- check g a
  case tf of
    x :~> r | Just Refl <- eqTy x ta -> Just (SomeTm r (App f' a'))
    _ -> Nothing
check _ (UN n) = Just (SomeTm SInt (Lit n))
check g (UP a b) = do
  SomeTm SInt a' <- check g a
  SomeTm SInt b' <- check g b
  pure (SomeTm SInt (Plus a' b'))
run :: U -> String
run u = case check CN u of
  Just (SomeTm SInt t) -> show (ev E t)
  Just (SomeTm SBool t) -> show (ev E t)
  Just (SomeTm (_ :~> _) _) -> "<fun>"
  Nothing -> "ill-typed"
main = do
  putStrLn (run (UA (UL UI (UP (UV 0) (UN 1))) (UN 41)))
  putStrLn (run (UA (UN 1) (UN 2)))
  putStrLn (run (UL (UI :=> UI) (UA (UV 0) (UN 2))))
  putStrLn (run (UA (UL (UI :=> UI) (UA (UV 0) (UN 2))) (UL UI (UP (UV 0) (UV 0)))))

{-# LANGUAGE DataKinds, GADTs, TypeFamilies, StandaloneKindSignatures, StandaloneDeriving, UndecidableInstances, LambdaCase #-}
module Main where
-- from an untyped term by a type checker to a typed one, and to a typed stack machine
import Data.Kind
import Data.Type.Equality
data Ty = TInt | TBool | Ty :-> Ty
infixr 5 :->
type STy :: Ty -> Type
data STy t where { SInt :: STy 'TInt; SBool :: STy 'TBool; SFun :: STy a -> STy b -> STy (a ':-> b) }
deriving instance Show (STy t)
instance TestEquality STy where
  testEquality SInt SInt = Just Refl
  testEquality SBool SBool = Just Refl
  testEquality (SFun a b) (SFun c d) | Just Refl <- testEquality a c, Just Refl <- testEquality b d = Just Refl
  testEquality _ _ = Nothing
type Elem :: [Ty] -> Ty -> Type
data Elem g t where { EZ :: Elem (t ': g) t; ES :: Elem g t -> Elem (u ': g) t }
type Term :: [Ty] -> Ty -> Type
data Term g t where
  Var :: Elem g t -> Term g t
  Lam :: STy a -> Term (a ': g) b -> Term g (a ':-> b)
  App :: Term g (a ':-> b) -> Term g a -> Term g b
  Lit :: Int -> Term g 'TInt
  BoolL :: Bool -> Term g 'TBool
  Op :: Prim a b c -> Term g a -> Term g b -> Term g c
  If :: Term g 'TBool -> Term g t -> Term g t -> Term g t
  Fix :: Term (t ': g) t -> Term g t
data Prim a b c where { Plus, Minus, Times :: Prim 'TInt 'TInt 'TInt; Less :: Prim 'TInt 'TInt 'TBool }
type family Val (t :: Ty) :: Type where { Val 'TInt = Int; Val 'TBool = Bool; Val (a ':-> b) = Val a -> Val b }
data Env (g :: [Ty]) where { Nil :: Env '[]; (:&) :: Val t -> Env g -> Env (t ': g) }
infixr 5 :&
look :: Elem g t -> Env g -> Val t
look EZ (x :& _) = x
look (ES e) (_ :& r) = look e r
prim :: Prim a b c -> Val a -> Val b -> Val c
prim = \case { Plus -> (+); Minus -> (-); Times -> (*); Less -> (<) }
eval :: Env g -> Term g t -> Val t
eval e = \case
  Var v -> look v e
  Lam _ b -> \x -> eval (x :& e) b
  App f a -> eval e f (eval e a)
  Lit n -> n
  BoolL b -> b
  Op p a b -> prim p (eval e a) (eval e b)
  If c t f -> if eval e c then eval e t else eval e f
  Fix b -> let x = eval (x :& e) b in x
data U = UV String | UL String (Some STy) U | UA U U | UN Int | UB Bool | UP String U U | UI U U U | UF String (Some STy) U
data Some f = forall t. Some (f t)
data Ctx (g :: [Ty]) where { CNil :: Ctx '[]; CCons :: String -> STy t -> Ctx g -> Ctx (t ': g) }
data Typed g = forall t. Typed (STy t) (Term g t)
find' :: String -> Ctx g -> Either String (Typed g)
find' x CNil = Left ("unbound " ++ x)
find' x (CCons y t g) | x == y = Right (Typed t (Var EZ))
                      | otherwise = find' x g >>= \case { Typed u (Var e) -> Right (Typed u (Var (ES e))); _ -> Left "impossible" }
check :: Ctx g -> U -> Either String (Typed g)
check g = \case
  UV x -> find' x g
  UN n -> Right (Typed SInt (Lit n))
  UB b -> Right (Typed SBool (BoolL b))
  UL x (Some t) b -> do { Typed u b' <- check (CCons x t g) b; Right (Typed (SFun t u) (Lam t b')) }
  UA f a -> do
    Typed tf f' <- check g f
    Typed ta a' <- check g a
    case tf of
      SFun d c | Just Refl <- testEquality d ta -> Right (Typed c (App f' a'))
               | otherwise -> Left ("argument " ++ show ta ++ ", wanted " ++ show d)
      _ -> Left ("not a function: " ++ show tf)
  UP o a b -> do
    Typed SInt a' <- want =<< check g a
    Typed SInt b' <- want =<< check g b
    case o of { "+" -> ok SInt (Op Plus a' b'); "-" -> ok SInt (Op Minus a' b'); "*" -> ok SInt (Op Times a' b'); "<" -> ok SBool (Op Less a' b'); _ -> Left o }
  UI c t f -> do
    Typed tc c' <- check g c
    Refl <- maybe (Left "test not Bool") Right (testEquality tc SBool)
    Typed a t' <- check g t
    Typed b f' <- check g f
    Refl <- maybe (Left ("branches " ++ show a ++ " and " ++ show b)) Right (testEquality a b)
    ok a (If c' t' f')
  UF x (Some t) b -> do
    Typed u b' <- check (CCons x t g) b
    case testEquality t u of { Just Refl -> ok t (Fix b'); Nothing -> Left "fix" }
  where ok :: STy t -> Term g t -> Either String (Typed g)
        ok t e = Right (Typed t e)
        want :: Typed g -> Either String (Typed g)
        want r@(Typed SInt _) = Right r
        want (Typed t _) = Left ("wanted Int, got " ++ show t)
instance MonadFail (Either String) where fail = Left
-- first-order part compiled to a stack machine indexed by its stack
data Code (g :: [Ty]) (s :: [Ty]) (s' :: [Ty]) where
  Halt :: Code g s s
  Push :: Val t -> Code g (t ': s) s' -> Code g s s'
  Fetch :: Elem g t -> Code g (t ': s) s' -> Code g s s'
  Prim2 :: Prim a b c -> Code g (c ': s) s' -> Code g (b ': a ': s) s'
  Branch :: Code g s s1 -> Code g s s1 -> Code g s1 s' -> Code g ('TBool ': s) s'
exec :: Env g -> Code g s s' -> Env s -> Env s'
exec _ Halt s = s
exec e (Push v k) s = exec e k (v :& s)
exec e (Fetch v k) s = exec e k (look v e :& s)
exec e (Prim2 p k) (b :& a :& s) = exec e k (prim p a b :& s)
exec e (Branch t f k) (b :& s) = exec e k (exec e (if b then t else f) s)
compile :: Term g t -> Code g (t ': s) s' -> Maybe (Code g s s')
compile (Lit n) k = Just (Push n k)
compile (BoolL b) k = Just (Push b k)
compile (Var v) k = Just (Fetch v k)
compile (Op p a b) k = compile a =<< compile b (Prim2 p k)
compile (If c t f) k = do { t' <- compile t Halt; f' <- compile f Halt; compile c (Branch t' f' k) }
compile _ _ = Nothing
top :: Env (t ': s) -> Val t
top (x :& _) = x
int, bool :: Some STy
int = Some SInt
bool = Some SBool
report :: U -> String
report u = case check CNil u of
  Left e -> "error: " ++ e
  Right (Typed t e) -> show t ++ " " ++ sh t (eval Nil e) ++ maybe "" (\c -> " / " ++ sh t (top (exec Nil c Nil))) (compile e Halt)
  where sh :: STy t -> Val t -> String
        sh SInt n = show n
        sh SBool b = show b
        sh (SFun SInt b) f = "\\ -> " ++ sh b (f 5)
        sh _ _ = "<fun>"
main :: IO ()
main = mapM_ (putStrLn . report)
  [ UP "+" (UN 2) (UP "*" (UN 3) (UN 4)), UI (UP "<" (UN 1) (UN 2)) (UN 10) (UN 20), UL "x" int (UP "*" (UV "x") (UV "x"))
  , UA (UF "f" (Some (SFun SInt SInt)) (UL "n" int (UI (UP "<" (UV "n") (UN 1)) (UN 1) (UP "*" (UV "n") (UA (UV "f") (UP "-" (UV "n") (UN 1))))))) (UN 10)
  , UA (UN 1) (UN 2), UI (UB True) (UN 1) (UB False), UL "f" (Some (SFun SBool SInt)) (UA (UV "f") (UN 1)), UV "z", UP "+" (UB True) (UN 1), UA (UL "b" bool (UI (UV "b") (UB False) (UB True))) (UB False) ]

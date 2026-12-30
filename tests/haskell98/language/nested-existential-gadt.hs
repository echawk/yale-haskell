{-# LANGUAGE GADTs, DataKinds, KindSignatures, LambdaCase, TypeFamilies #-}
module Main where
import Data.Kind
data Ty = TInt | Ty :-> Ty
data STy (t :: Ty) where { SInt :: STy 'TInt; SFun :: STy a -> STy b -> STy (a ':-> b) }
data Tm :: Ty -> Type where { I :: Int -> Tm 'TInt; F :: (Int -> Int) -> Tm ('TInt ':-> 'TInt); A :: Tm (a ':-> b) -> Tm a -> Tm b }
data Typed = forall t. Typed (STy t) (Tm t)
check :: STy t -> Int -> Either String (Tm t)
check SInt n = Right (I n)
check _ _ = Left "no"
f1, f2, f3 :: Either String Typed -> Either String Typed
f1 m = m >>= \case
  Typed (SFun p r) f' -> Typed r . A f' <$> check p 1
  Typed t _ -> Left "function"
f2 m = m >>= \x -> case x of
  Typed (SFun p r) f' -> Typed r . A f' <$> check p 1
  Typed t _ -> Left "function"
f3 m = m >>= \x -> case x of
  Typed (SFun p r) f' -> fmap (\y -> Typed r (A f' y)) (check p 1)
  Typed t _ -> Left "function"
inc = Typed (SFun SInt SInt) (F (+ 1))
eval :: Tm t -> Val t
eval (I n) = n
eval (F f) = f
eval (A f x) = eval f (eval x)
type family Val t where { Val 'TInt = Int; Val (a ':-> b) = Val a -> Val b }
sh :: Either String Typed -> String
sh (Right (Typed SInt e)) = show (eval e)
sh (Right _) = "function"
sh (Left e) = e
main = mapM_ (putStrLn . sh) (concat [[f (Right inc), f (Right (Typed SInt (I 1))), f (Left "x")] | f <- [f1, f2, f3]])

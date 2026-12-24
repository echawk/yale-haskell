-- GHC.TypeLits: arithmetic, comparison, symbols, numbers known at run time;
-- a repeated variable in a type family's equation (Same a a).
{-# LANGUAGE DataKinds, TypeFamilies, TypeOperators, UndecidableInstances, ScopedTypeVariables, TypeApplications, AllowAmbiguousTypes, NoStarIsType, GADTs, KindSignatures, FlexibleInstances, FlexibleContexts, RankNTypes #-}
module Main where
import GHC.TypeLits
import Data.Proxy
import Data.Kind
import Data.Type.Equality
import Data.Type.Bool
type family Fact (n :: Nat) :: Nat where { Fact 0 = 1; Fact n = n * Fact (n - 1) }
type family Same a b :: Bool where { Same a a = 'True; Same a b = 'False }
type family Length (xs :: [k]) :: Nat where { Length '[] = 0; Length (x ': xs) = 1 + Length xs }
type family Elem (x :: k) (xs :: [k]) :: Bool where { Elem x '[] = 'False; Elem x (x ': xs) = 'True; Elem x (y ': xs) = Elem x xs }
class KB (b :: Bool) where kb :: Bool
instance KB 'True where kb = True
instance KB 'False where kb = False
class KO (b :: Ordering) where ko :: Ordering
instance KO 'LT where ko = LT
instance KO 'EQ where ko = EQ
instance KO 'GT where ko = GT
newtype Mod' (n :: Nat) = Mod' Integer deriving (Eq)
instance KnownNat n => Show (Mod' n) where show (Mod' x) = show x ++ " mod " ++ show (natVal (Proxy :: Proxy n))
instance KnownNat n => Num (Mod' n) where
  Mod' a + Mod' b = mk (a + b); Mod' a * Mod' b = mk (a * b); negate (Mod' a) = mk (negate a)
  abs = id; signum = id; fromInteger = mk
mk :: forall n. KnownNat n => Integer -> Mod' n
mk x = Mod' (x `mod` natVal (Proxy :: Proxy n))
data Matrix (r :: Nat) (c :: Nat) = Matrix [[Int]] deriving Show
mul :: Matrix r k -> Matrix k c -> Matrix r c
mul (Matrix a) (Matrix b) = Matrix [ [ sum (zipWith (*) r c) | c <- cols ] | r <- a ] where cols = foldr (zipWith (:)) (repeat []) b
dims :: forall r c. (KnownNat r, KnownNat c) => Matrix r c -> (Integer, Integer)
dims _ = (natVal (Proxy @r), natVal (Proxy @c))
stack :: Matrix r c -> Matrix s c -> Matrix (r + s) c
stack (Matrix a) (Matrix b) = Matrix (a ++ b)
main = do
  print (natVal (Proxy @(Fact 6)), natVal (Proxy @(Length '[Int, Bool, Char])))
  print (kb @(Same Int Int), kb @(Same Int Bool), kb @(Elem Bool '[Int, Bool]), kb @(Elem Char '[Int, Bool]), kb @(3 <=? 4 && Not (5 <=? 4)))
  print (ko @(CmpNat 3 4), ko @(CmpSymbol "b" "a"), natVal (Proxy @(If (2 <=? 1) 10 20)))
  print (3 * 5 + 4 :: Mod' 7)
  let m = Matrix [[1,2],[3,4]] :: Matrix 2 2; n = Matrix [[1],[1]] :: Matrix 2 1
  print (mul m n, dims (mul m n), dims (stack m m), dims (stack m (stack m m)))
  case (someNatVal 5, someSymbolVal "hey") of
    (Just (SomeNat p), SomeSymbol q) -> do
      print (natVal p, symbolVal q)
      print (fmap (const "same") (sameNat p (Proxy @5)), fmap (const "same") (sameNat p (Proxy @6)))
      case sameNat p (Proxy @5) of { Just Refl -> print (mk 12 `add` (1 :: Mod' 5)); Nothing -> print "no" }
  where add :: Mod' n -> Mod' n -> Mod' n
        add (Mod' a) (Mod' b) = Mod' (a + b)

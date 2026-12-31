{-# LANGUAGE ImpredicativeTypes, DataKinds, TypeFamilies, UndecidableInstances, FunctionalDependencies, AllowAmbiguousTypes, GADTs #-}
import GHC.Exts (withDict)
import Data.Kind
import Data.Proxy

-- reflection's
class Reifies s a | s -> a where reflect :: proxy s -> a
data Skolem
reify :: forall a r. a -> (forall (s :: Type). Reifies s a => Proxy s -> r) -> r
reify a k = withDict @(Reifies Skolem a) @(forall proxy. proxy Skolem -> a) (const a) (k @Skolem) Proxy
{-# NOINLINE reify #-}

newtype Mod s = Mod Integer
instance Reifies s Integer => Num (Mod s) where
  Mod a + Mod b = norm (a + b)
  Mod a * Mod b = norm (a * b)
  negate (Mod a) = norm (negate a)
  abs = id; signum = id
  fromInteger = norm
norm :: forall s. Reifies s Integer => Integer -> Mod s
norm a = Mod (a `mod` reflect (Proxy :: Proxy s))
unMod :: Proxy s -> Mod s -> Integer
unMod _ (Mod a) = a

-- singletons'
type family Sing :: k -> Type
data Nat' = Z | S Nat'
data SNat' :: Nat' -> Type where { SZ :: SNat' Z; SS :: SNat' n -> SNat' (S n) }
type instance Sing = SNat'
class SingI (a :: Nat') where sing :: SNat' a
instance SingI Z where sing = SZ
instance SingI n => SingI (S n) where sing = SS sing
data SingInstance (a :: Nat') where SingInstance :: SingI a => SingInstance a
singInstance :: forall (a :: Nat'). SNat' a -> SingInstance a
singInstance s = with_sing_i SingInstance
  where with_sing_i :: (SingI a => SingInstance a) -> SingInstance a
        with_sing_i si = withDict @(SingI a) @(SNat' a) s si
withSingI :: forall n r. SNat' n -> (SingI n => r) -> r
withSingI sn r = case singInstance sn of SingInstance -> r
toInt :: SNat' n -> Int
toInt SZ = 0
toInt (SS n) = 1 + toInt n
val :: forall n. SingI n => Int
val = toInt (sing @n)

class Given a where given :: a
give :: forall a r. a -> (Given a => r) -> r
give a k = withDict @(Given a) @a a k
greet :: Given String => Int -> String
greet n = concat (replicate n given)

main :: IO ()
main = do
  print (reify 7 (\p -> unMod p (3 * 5 + negate 2)))
  print (reify 11 (\p -> reify 13 (\q -> (unMod p 100, unMod q 100))))
  print (reify "abc" (\p -> length (reflect p)))
  print (withSingI (SS (SS SZ)) (val @(S (S Z)))) 
  let go :: forall n. SNat' n -> Int
      go s = withSingI s (val @(S n))
  print (go (SS SZ))
  putStrLn (give "ab" (greet 3))
  print (give (3 :: Int) (given + 1 :: Int))

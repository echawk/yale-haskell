{-# LANGUAGE DataKinds, GADTs, TypeFamilies, NoStarIsType, UndecidableInstances #-}
module Main where
import GHC.TypeLits
import Data.Proxy
import Data.Type.Ord (Compare, Max)
import Data.Type.Equality
-- constraints with arithmetic beside a comparison, and what a comparison at run time tells
data Fin n where Fin :: (KnownNat i, i + 1 <= n) => Proxy i -> Fin n
finVal :: Fin n -> Integer
finVal (Fin p) = natVal p
twice :: forall n. (KnownNat n, 2 * n + 1 <= 9) => Proxy n -> Integer
twice p = 2 * natVal p
bigger :: forall a b. (KnownNat a, KnownNat b) => Proxy a -> Proxy b -> String
bigger a b = case cmpNat a b of
  LTI -> "less, " ++ show (natVal b)
  EQI -> "same, " ++ show (same a b)
  GTI -> "more, " ++ show (natVal a)
same :: (KnownNat a) => Proxy a -> Proxy a -> Integer
same a _ = natVal a
-- equations of a family compared with a result that uses the family itself
data a :| b
type family Elem e api where
  Elem e e = 'True
  Elem e (a :| b) = Or (Elem e a) (Elem e b)
  Elem e x = 'False
type family Or a b where { Or 'True b = 'True; Or 'False b = b }
need :: (Elem e api ~ 'True) => Proxy e -> Proxy api -> String
need _ _ = "there"
main :: IO ()
main = do
  print [finVal (Fin (Proxy :: Proxy 2) :: Fin 3), finVal (Fin (Proxy :: Proxy 0) :: Fin 1)]
  print (twice (Proxy :: Proxy 4))
  putStrLn (bigger (Proxy @3) (Proxy @5)); putStrLn (bigger (Proxy @5) (Proxy @5)); putStrLn (bigger (Proxy @9) (Proxy @5))
  print (cmpSymbol (Proxy @"a") (Proxy @"b"), cmpSymbol (Proxy @"b") (Proxy @"b"), cmpChar (Proxy @'z') (Proxy @'b'))
  putStrLn (need (Proxy @Int) (Proxy @(Bool :| Int :| Char)))

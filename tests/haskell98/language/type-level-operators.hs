-- GHC.TypeLits' operators with NoStarIsType.
-- (Div, Mod, Log2, AppendSymbol, someNatVal)
{-# LANGUAGE DataKinds, TypeOperators, KindSignatures, ScopedTypeVariables, TypeApplications, AllowAmbiguousTypes, UndecidableInstances, NoStarIsType #-}
import GHC.TypeLits
import Data.Proxy
import Data.Kind (Type)
newtype Vec (n :: Nat) a = Vec [a] deriving Show
app :: Vec n a -> Vec m a -> Vec (n + m) a
app (Vec a) (Vec b) = Vec (a ++ b)
size :: forall n a. KnownNat n => Vec n a -> Integer
size _ = natVal (Proxy @n)
v2 :: Vec 2 Int
v2 = Vec [1,2]
v3 :: Vec 3 Int
v3 = Vec [3,4,5]
main = do
  print (size (app v2 v3))
  print (natVal (Proxy :: Proxy (2 * 3 + 1)), natVal (Proxy @(2 ^ 10)), natVal (Proxy @(10 - 3)))
  putStrLn (symbolVal (Proxy @(AppendSymbol "ab" "cd")))
  case someNatVal 7 of { Just (SomeNat p) -> print (natVal p); Nothing -> putStrLn "neg" }
  print (natVal (Proxy @(Div 17 5)), natVal (Proxy @(Mod 17 5)), natVal (Proxy @(Log2 1000)))

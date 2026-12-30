-- a type family's equation with a pattern that is an application, f a
{-# LANGUAGE TypeFamilies, DataKinds, PolyKinds, UndecidableInstances #-}
import Data.Kind
import Data.Proxy
import GHC.TypeLits

type family Head (t :: k) :: Type where
  Head (f a) = Head' f
  Head a = Proxy a

type Head' :: forall k. k -> Type
type family Head' f where
  Head' (f a) = Head' f
  Head' f = Proxy f

type family Args (t :: Type) :: [Type] where
  Args (f a b) = '[a, b]
  Args (f a) = '[a]
  Args a = '[]

type family Len (xs :: [k]) :: Nat where
  Len '[] = 0
  Len (x : xs) = 1 + Len xs

h1 :: Head (Maybe Int) -> Proxy Maybe
h1 = id
h2 :: Head (Either Int Bool) -> Proxy Either
h2 = id
h3 :: Head Int -> Proxy Int
h3 = id
h4 :: Head 3 -> Proxy 3
h4 = id
h5 :: Head [Int] -> Proxy []
h5 = id
h6 :: Head (Int -> Bool) -> Proxy (->)
h6 = id

arity :: forall t. KnownNat (Len (Args t)) => Proxy t -> Integer
arity _ = natVal (Proxy :: Proxy (Len (Args t)))

main :: IO ()
main = do
  print (h1 Proxy, h2 Proxy, h3 Proxy, h4 Proxy, h5 Proxy)
  h6 Proxy `seq` print [arity (Proxy :: Proxy Int), arity (Proxy :: Proxy [Int]), arity (Proxy :: Proxy (Either Int Bool)),
         arity (Proxy :: Proxy (Int -> Int)), arity (Proxy :: Proxy (Int, Int, Int))]

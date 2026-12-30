-- the instance context at a type a match refines
{-# LANGUAGE DataKinds, GADTs, AllowAmbiguousTypes, UndecidableInstances, FunctionalDependencies #-}
module Main where
import Data.Kind
import Data.Proxy
data Rec (xs :: [(Type,Type)]) where
  Nil  :: Rec '[]
  Cons :: Proxy x -> a -> Rec xs -> Rec ('(x, a) ': xs)
class Has x r a | x r -> a where get :: r -> a
instance {-# OVERLAPS #-} a ~ b => Has foo (Rec ('(foo, a) ': xs)) b where
  get (Cons _ v _) = v
instance Has foo (Rec xs) b => Has foo (Rec ('(bar, a) ': xs)) b where
  get (Cons _ _ vs) = get @foo vs
x :: Rec '[ '(Int, Char), '(Bool, String)]
x = Cons Proxy 'a' (Cons Proxy "b" Nil)
main = do
  print (get @Int x)
  print (get @Bool x)

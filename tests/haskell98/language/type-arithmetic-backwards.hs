{-# LANGUAGE DataKinds, TypeOperators, TypeFamilies, GADTs, NoStarIsType #-}
-- GHC.TypeLits' arithmetic decides its arguments where its result is known
import GHC.TypeLits
import Data.Proxy
newtype Vec (n :: Nat) a = Vec [a] deriving Show
nil :: Vec 0 a
nil = Vec []
cons :: a -> Vec n a -> Vec (n + 1) a
cons x (Vec xs) = Vec (x : xs)
tl :: Vec (n + 1) a -> Vec n a
tl (Vec xs) = Vec (tail xs)
size :: forall n a. KnownNat n => Vec n a -> Integer
size _ = natVal (Proxy :: Proxy n)
both :: Vec n a -> Vec n b -> Vec n (a, b)
both (Vec a) (Vec b) = Vec (zip a b)
split2 :: Proxy (x * 2) -> Proxy x
split2 _ = Proxy
suffix :: Proxy (AppendSymbol "get" s) -> Proxy s
suffix _ = Proxy
main = do
  let v = cons 'a' (cons 'b' (cons 'c' nil))
  print (size v, size (tl v), size (tl (tl v)))
  print (tl (both v v))
  print (natVal (split2 (Proxy :: Proxy 10)))
  putStrLn (symbolVal (suffix (Proxy :: Proxy "getName")))

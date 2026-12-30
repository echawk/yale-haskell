{-# LANGUAGE UndecidableInstances, UndecidableSuperClasses, TypeFamilies, DataKinds, PolyKinds, ConstraintKinds, AllowAmbiguousTypes #-}
-- constraints for each type of a list, as sop-core writes them: a class whose
-- superclass is a family of constraints, given to the rest of the list by a match
import Data.Kind
import Data.Proxy
data NP (f :: k -> Type) (xs :: [k]) where
  Nil :: NP f '[]
  (:*) :: f x -> NP f xs -> NP f (x ': xs)
infixr 5 :*
data NS (f :: k -> Type) (xs :: [k]) where
  Z :: f x -> NS f (x ': xs)
  S :: NS f xs -> NS f (x ': xs)
newtype I a = I a
newtype K a b = K a
class SListI (xs :: [k]) where len :: Proxy xs -> Int
instance SListI '[] where len _ = 0
instance SListI xs => SListI (x ': xs) where len _ = 1 + len (Proxy :: Proxy xs)
class (AllF c xs, SListI xs) => All (c :: k -> Constraint) (xs :: [k])
instance All c '[]
instance (c x, All c xs) => All c (x ': xs)
type family AllF (c :: k -> Constraint) (xs :: [k]) :: Constraint where
  AllF _ '[]       = ()
  AllF c (x ': xs) = (c x, All c xs)
hcmap :: forall c f g xs. All c xs => (forall a. c a => f a -> g a) -> NP f xs -> NP g xs
hcmap _ Nil = Nil
hcmap f (x :* xs) = f x :* hcmap @c f xs
hcollapse :: NP (K a) xs -> [a]
hcollapse Nil = []
hcollapse (K a :* as) = a : hcollapse as
class (AllF (All c) xss) => All2 c xss
instance AllF (All c) xss => All2 c xss
showSum :: All2 Show xss => NS (NP I) xss -> String
showSum (Z xs) = unwords (hcollapse (hcmap @Show (\(I a) -> K (show a)) xs))
showSum (S s) = "S " ++ showSum s
lens :: forall xs. All Show xs => NP I xs -> [Int]
lens Nil = [0]
lens (_ :* r) = len (Proxy :: Proxy xs) : lens r
main = do
  let v = I 'x' :* I True :* I "abc" :* I (3 :: Int) :* Nil
  print (hcollapse (hcmap @Show (\(I a) -> K (show a)) v))
  print (lens v)
  putStrLn (showSum (S (Z (I 1 :* I 'c' :* Nil)) :: NS (NP I) '[ '[Bool], '[Int, Char]]))
  print (sh ('x' ::* True ::* Nil'))
data HL xs where
  Nil' :: HL '[]
  (::*) :: x -> HL xs -> HL (x ': xs)
infixr 5 ::*
sh :: All Show xs => HL xs -> [String]
sh Nil' = []
sh (x ::* xs) = show x : sh xs

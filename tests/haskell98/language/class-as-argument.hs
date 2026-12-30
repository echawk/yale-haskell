{-# LANGUAGE AllowAmbiguousTypes, TypeFamilies, DataKinds, UndecidableInstances, UndecidableSuperClasses #-}
-- a class that only constraints mention: one @Show show 'c'; and a class applied
-- to some of its arguments as a type's argument: All (All f)
import Data.Kind
one :: forall c x. c x => (forall a. c a => a -> String) -> x -> String
one f x = f x
unscoped :: c x => (forall a. c a => a -> String) -> x -> String
unscoped f x = f x
type family F (c :: Type -> Constraint) x :: Constraint
type instance F c [a] = (c a, c Int)
data T x where
  T :: a -> T [a]
two :: forall c x. F c x => (forall a. c a => a -> String) -> T x -> (String, String)
two f (T x) = (f x, f (3 :: Int))
type family AllF (c :: k -> Constraint) (xs :: [k]) :: Constraint where
  AllF _ '[] = ()
  AllF c (x ': xs) = (c x, All c xs)
class AllF c xs => All (c :: k -> Constraint) (xs :: [k])
instance All c '[]
instance (c x, All c xs) => All c (x ': xs)
type All2 f = All (All f)
data NP xs where
  Nil :: NP '[]
  (:*) :: x -> NP xs -> NP (x ': xs)
infixr 5 :*
data NS xss where
  Z :: NP xs -> NS (xs ': xss)
  S :: NS xss -> NS (xs ': xss)
shows' :: All Show xs => NP xs -> [String]
shows' Nil = []
shows' (x :* xs) = show x : shows' xs
sum' :: All2 Show xss => NS xss -> [String]
sum' (Z xs) = shows' xs
sum' (S s) = sum' s
main :: IO ()
main = do
  putStrLn (one @Show show 'c' ++ unscoped @Show show True)
  print (two @Show show (T 'c'))
  print (sum' (S (Z (1 :* "a" :* Nil)) :: NS '[ '[Bool], '[Int, String]]))

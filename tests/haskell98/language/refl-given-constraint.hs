-- A match on a type equality lets a given constraint be used at the other type.
{-# LANGUAGE GADTs, DataKinds, MultiParamTypeClasses, FunctionalDependencies, FlexibleInstances, UndecidableInstances, FlexibleContexts #-}
module Main where
import Data.Type.Equality
import Data.Kind
eqVia :: Eq a => a :~: b -> b -> b -> Bool
eqVia Refl x y = x == y
showVia :: Show [a] => [a] :~: b -> b -> String
showVia Refl x = show x
data E a where
  L :: Show b => b -> E [b]
  P :: E a -> E b -> E (a, b)
  I :: Int -> E Int
sh :: E a -> a -> String
sh (L b) xs = show (b : xs)
sh (P a b) (x, y) = sh a x ++ sh b y
sh (I n) m = show (n + m)
class Conv a b | a -> b where conv :: a -> b
instance Conv Int String where conv = show
instance Conv Bool Int where conv = fromEnum
data W a where { WI :: W Int; WB :: W Bool }
useG :: Conv a b => a :~: c -> c -> b
useG Refl x = conv x
data HList (ts :: [Type]) where
  HNil :: HList '[]
  (:&) :: t -> HList ts -> HList (t ': ts)
infixr 5 :&
class Has t ts where get :: HList ts -> t
instance {-# OVERLAPPING #-} Has t (t ': ts) where get (x :& _) = x
instance Has t ts => Has t (u ': ts) where get (_ :& xs) = get xs
main :: IO ()
main = do
  print (eqVia Refl 'a' 'a', eqVia Refl 1 (2 :: Int))
  putStrLn (showVia Refl "xy")
  putStrLn (sh (P (L 'a') (I 3)) ("bc", 4))
  putStrLn (useG Refl (5 :: Int))
  let h = (3 :: Int) :& 'x' :& True :& HNil
  print (get h :: Int, get h :: Char, get h :: Bool)

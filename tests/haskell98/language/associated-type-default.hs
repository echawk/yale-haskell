-- TypeFamilies: a class's default for its associated types.
{-# LANGUAGE TypeFamilies, MultiParamTypeClasses, DeriveAnyClass, DerivingStrategies, DefaultSignatures #-}
module Main where
import qualified Data.Map as M
class Container f where
  type Elem f
  type Elem f = Int
  type Key f k
  type Key f k = Maybe k
  toL :: f -> [Elem f]
  key :: f -> k -> Key f k
  default key :: (Key f k ~ Maybe k) => f -> k -> Key f k
  key _ = Just
newtype Ints = Ints [Int]
instance Container Ints where toL (Ints xs) = xs
instance Container [a] where
  type Elem [a] = a
  toL = id
instance Container (M.Map k v) where
  type Elem (M.Map k v) = (k, v)
  type Key (M.Map k v) x = [x]
  toL = M.toList
  key _ x = [x, x]
class Conv a b where
  type Res a b
  type Res a b = (b, a)
  conv :: a -> b -> Res a b
  default conv :: (Res a b ~ (b, a)) => a -> b -> Res a b
  conv x y = (y, x)
instance Conv Int Bool
instance Conv Char Bool where
  type Res Char Bool = String
  conv c b = if b then [c] else ""
class Named a where
  type Name a
  type instance Name a = String
  name :: a -> Name a
  default name :: (Name a ~ String) => a -> Name a
  name _ = "anonymous"
data T = T deriving anyclass Named
main :: IO ()
main = do
  print (sum (toL (Ints [1, 2, 3])))
  print (toL "abc", toL (M.fromList [(1 :: Int, 'x')]))
  print (key (Ints []) 'k', key (M.fromList [(1 :: Int, 'x')]) True, key "s" 'c')
  print (conv (3 :: Int) True, conv 'c' True)
  putStrLn (name T)

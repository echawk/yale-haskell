{-# LANGUAGE TypeFamilies, DataKinds, FunctionalDependencies, AllowAmbiguousTypes, UndecidableInstances #-}
-- A method used at a type argument, with a constraint of its own beside the
-- instance's.
module Main where
newtype C r a = C { unC :: r }
instance Functor (C r) where fmap _ (C r) = C r
class G f r a | f r -> a where gf :: Functor g => (a -> g a) -> r -> g r
instance G f Int Int where gf g x = g x
instance P (T f r) f r a => G f [r] a where gf g x = gp @(T f r) @f g x
instance (G f r a, G f s a) => G f (r, s) a where gf g (x, y) = fmap (\x' -> (x', y)) (gf @f g x)
class P b f r a | b f r -> a where gp :: Functor g => (a -> g a) -> [r] -> g [r]
instance G f r a => P 'True f r a where { gp g (x : xs) = (: xs) <$> gf @f g x; gp _ [] = error "empty" }
type family T f r where { T f Int = 'True; T f [r] = T f r; T f (r, s) = T f r }
main :: IO ()
main = do
  print (unC (gf @Int C [3 :: Int]))
  print (unC (gf @Bool C [([4 :: Int], 7 :: Int)]))
  print (gf @() (\x -> [x, x + 1]) [(1 :: Int, 2 :: Int), (3, 4)])

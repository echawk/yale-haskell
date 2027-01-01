-- an instance's constraint that another instance takes apart
{-# LANGUAGE TypeFamilies, FlexibleContexts, UndecidableInstances, ScopedTypeVariables #-}
module Main where
class (Ord a, Show a) => IsA a
instance IsA Char
class (IsA (AtomOf f), Pr f) => Form f where { type AtomOf f; at :: AtomOf f -> f }
class Pr f where pr :: f -> String
class Form f => Prop f where { orr :: f -> f -> f; fld :: (f -> f -> r) -> (AtomOf f -> r) -> f -> r }
data P a = A a | Or (P a) (P a) deriving (Eq, Ord)
instance (Prop (P a), Show a) => Show (P a) where
  showsPrec p x = showP p x
showP :: (Prop f, Show f) => Int -> f -> ShowS
showP p = fld (\a b -> showParen (p > 1) (showP 2 a . showString " | " . showP 2 b)) (shows)
instance IsA a => Pr (P a) where pr x = show (x == x)
instance IsA a => Form (P a) where { type AtomOf (P a) = a; at = A }
instance IsA a => Prop (P a) where { orr = Or; fld o a (A x) = a x; fld o a (Or x y) = o x y }
eqs :: (Eq a, Show a) => a -> a -> String
eqs x y = show x ++ show (x == y)
class Sh a where sh :: a -> String
data B a = B a
instance Show (Maybe a) => Sh (B a) where sh (B x) = show (Just x)
class C f where nm :: f -> Int
instance (C (B a), Show a) => Show (B a) where show x@(B a) = show a ++ show (nm x)
instance Show a => C (B a) where nm (B x) = length (show x)
main = do
  let fm = A 'a' `orr` (A 'b' `orr` A 'c') :: P Char
  print fm
  putStrLn (eqs fm (at 'x'))
  putStrLn (sh (B 'x'))
  print [B True]

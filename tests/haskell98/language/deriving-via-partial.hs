-- deriving via a type constructor, and a constructor of type a -> (b -> T a)
{-# LANGUAGE DerivingVia, GADTs #-}
module Main where
newtype Flip p a b = Flip (p b a)
newtype L b = L [b] deriving Show
newtype Par a = Par (Maybe a)
  deriving (Functor, Foldable) via Maybe
  deriving stock Show
newtype Pr a b = Pr (a, b)
  deriving (Eq, Show)
  deriving Functor via ((,) a)
data T a where
  C :: Int -> (a -> T a)
main = do
  print (fmap (+1) (Par (Just 2)), sum (Par (Just 5)))
  print (fmap (+1) (Pr ('a', 2)))
  case C 1 'x' of C n c -> print (n, c)

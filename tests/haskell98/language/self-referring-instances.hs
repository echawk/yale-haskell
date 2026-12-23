{-# LANGUAGE UndecidableInstances, FlexibleContexts #-}
-- Instances whose context leads back to the instance itself: the
-- dictionary is recursive (GHC's typecheck/should_run/tcrun030, tcrun032
-- and T3500a are of this kind).
module Main where

newtype Fix f = In (f (Fix f))

instance Show (f (Fix f)) => Show (Fix f) where
  showsPrec d (In x) = showParen (d > 10) (showString "In " . showsPrec 11 x)

instance Eq (f (Fix f)) => Eq (Fix f) where
  In a == In b = a == b

instance (Eq (f (Fix f)), Ord (f (Fix f))) => Ord (Fix f) where
  compare (In a) (In b) = compare a b

data ListF a r = Nil | Cons a r deriving (Show, Eq, Ord)

data D r = ZeroD | SuccD (r (D r))

instance Eq (r (D r)) => Eq (D r) where
  ZeroD   == ZeroD   = True
  SuccD a == SuccD b = a == b
  _       == _       = False

list :: [a] -> Fix (ListF a)
list = foldr (\x r -> In (Cons x r)) (In Nil)

main :: IO ()
main = do
  print (list [1, 2 :: Int])
  print (list "ab" == list "ab", list "ab" == list "b")
  print (compare (list [1, 2 :: Int]) (list [1, 3]), maximum [list "b", list "az"])
  let d = SuccD [SuccD [ZeroD], ZeroD]
  print (d == d, d == SuccD [ZeroD])

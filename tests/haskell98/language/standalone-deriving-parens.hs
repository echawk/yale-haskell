{-# LANGUAGE GADTs, StandaloneDeriving, DerivingVia, MultiParamTypeClasses, FlexibleInstances #-}
-- The head of a standalone deriving declaration in parentheses (GHC's
-- indexed-types/should_run/T4235).
data Bar a where
  P :: Int -> Bar Int
  Q :: Bar Int

deriving instance (Eq (Bar Int))
deriving stock instance (Show (Bar a))

data T a = T a a
deriving instance (Eq a) => (Eq (T a))
deriving instance Ord a => (Ord (T a))

newtype N = N Int
deriving newtype instance (Num N)
deriving via Int instance (Show N)

class Size i a where size :: i -> a -> Int
instance Size Bool Int where size b n = if b then n else 0
deriving newtype instance (Size Bool N)

main :: IO ()
main = do
  print [P 3 == P 3, P 4 == Q]
  print [P 3, Q]
  print (T 1 2 < T 1 (3 :: Int), T 'a' 'b' == T 'a' 'b')
  print (N 3 + 4)
  print (size True (N 9))

{-# LANGUAGE GADTs, EmptyDataDeriving, StandaloneDeriving #-}
-- Derived instances: of a type without constructors, whose values are not
-- looked at, and Show of operators declared with GADT syntax, infix when
-- they have a fixity declaration.
import Data.Function (fix)

data Empty deriving (Eq, Ord)
data Z
deriving instance Eq Z

infix 5 :*:
infixr 3 `Named`
data T a where
  (:*:)   :: Int -> a -> T a
  (:+:)   :: Char -> T a -> T a
  Named   :: Int -> Int -> T a
  deriving Show

data P = (:%:) Int Int deriving Show
infix 4 :%:

main :: IO ()
main = do
  print (fix id == (fix id :: Empty))
  print (compare (fix id) (fix id :: Empty), fix id < (fix id :: Empty))
  print (undefined == (undefined :: Z))
  print ('x' :+: (3 :*: True))
  print (Just (3 :*: 'c'), Named 1 2 :: T ())
  print (Just (1 :%: 2))

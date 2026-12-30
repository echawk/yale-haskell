{-# LANGUAGE GADTs, ExistentialQuantification #-}
-- a local function without a signature whose match gives a hidden type,
-- which has classes, the type of the function's result (JuicyPixels' lookup)
module Main where
import Prelude hiding (lookup)
import Data.Type.Equality ((:~:)(Refl))

data Key a where
  Name :: Key String
  Size :: Int -> Key Int

data Elem k = forall a. (Show a, Eq a) => k a :=> a

same :: Key a -> Key b -> Maybe (a :~: b)
same Name Name = Just Refl
same (Size m) (Size n) | m == n = Just Refl
same _ _ = Nothing

lookup :: Key a -> [Elem Key] -> Maybe a
lookup k = go where
  go [] = Nothing
  go ((k2 :=> v) : rest) = case same k k2 of
    Nothing -> go rest
    Just Refl -> Just v

main :: IO ()
main = do
  let table = [Size 1 :=> 10, Name :=> "yale", Size 2 :=> 20]
  print (lookup Name table)
  print (lookup (Size 2) table, lookup (Size 3) table)

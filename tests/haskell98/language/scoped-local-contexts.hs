{-# LANGUAGE ScopedTypeVariables #-}
-- local signatures whose contexts name the enclosing binding's type
-- variables: they take no dictionary of their own
import qualified Data.Map as M
import Data.List (intercalate)

class C a where { foo :: a -> Int -> a; nil :: a }
instance C Int where { foo a b = a + b; nil = 0 }
instance C [b] where { foo a n = drop n a; nil = [] }

mutual :: forall a. (C a) => a -> Int -> a
mutual d n = go d n
  where
    go, go' :: C a => a -> Int -> a
    go x 0 = x
    go x k = go' x k
    go' x k = go (foo x k) (k - 1)

-- one with a type variable of its own besides
both :: forall a. (Show a, C a) => a -> String
both d = go (3 :: Int) d ++ go "x" d
  where
    go :: (Show a, Show b) => b -> a -> String
    go b a = show b ++ "/" ++ show a ++ stop [b] a
    stop :: (Show a, Show b) => b -> a -> String
    stop b a = if length (show b) > 12 then "." else go b (foo a 1)

-- the group beside a binding with no signature
mixed :: forall k v. (Ord k, Show k, Show v) => M.Map k v -> String
mixed m = intercalate "," (walk (M.toList m))
  where
    walk [] = []
    walk ((k, v) : r) = item k v : rest r
    rest :: (Show k, Show v) => [(k, v)] -> [String]
    rest [] = ["end"]
    rest kvs = walk (filter ((/= least) . fst) kvs)
    item :: (Show k, Show v) => k -> v -> String
    item k v = show k ++ "=" ++ show v
    least = fst (M.findMin m)

main :: IO ()
main = do
  print (mutual (1 :: Int) 3, mutual "abcdefghijk" 3)
  putStrLn (both (2 :: Int))
  putStrLn (both "pqrstuvw")
  putStrLn (mixed (M.fromList [(1 :: Int, 'a'), (2, 'b'), (3, 'c')]))

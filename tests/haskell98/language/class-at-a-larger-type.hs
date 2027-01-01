{-# LANGUAGE UndecidableInstances #-}
-- a class that needs another class at a larger type, and its instances
module Main where
class Ds a where { ds :: a -> String; dsl :: a -> Int; dsl _ = 1 }
instance Ds Int where ds n = "#" ++ show n
instance Ds a => Ds [a] where ds xs = "[" ++ concatMap ds xs ++ "]"
instance Ds a => Ds (Maybe a) where ds = maybe "-" ds
class (Ds (Maybe a), Show a) => Both a where both :: a -> String; both x = ds (Just x) ++ show x
instance Both Int
instance (Both a, Ds a) => Both [a]
class (Ds [a], Both a) => Three a where three :: a -> String; three x = ds [x] ++ both x ++ show (dsl [x])
instance Three Int
instance (Three a, Ds a) => Three [a]
instance (Both b, Ds b, Ds (Maybe a), Show a) => Three (b, a) where three (b, a) = both b ++ ds (Just a) ++ show (b, a)
instance (Show a, Show b, Ds (Maybe a)) => Ds (a, b) where ds (a, _) = ds (Just a)
instance (Both b, Ds b, Ds (Maybe a), Show a) => Both (b, a)
main = do
  putStrLn (three (4 :: Int) ++ three [[4 :: Int], [5]])
  putStrLn (three (4 :: Int, [5 :: Int]))
  putStrLn (both (4 :: Int))
  putStrLn (both [4 :: Int, 5])

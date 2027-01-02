{-# LANGUAGE GHC2021, QuantifiedConstraints, UndecidableInstances #-}
-- A class whose only content is a quantified superclass, in an instance's
-- context: its dictionary is passed once.
module Main where
class (forall x. Show x => Show (f x)) => ShowF f
instance ShowF Maybe
data W f = W (f Int)
data Q g = Q (g Int) (g Bool)
class C a where c :: a -> String
instance ShowF f => C (W f) where c (W a) = show a
instance (forall x. Show x => Show (g x)) => C (Q g) where c (Q x y) = show x ++ show y
main = putStrLn (c (W (Just 1))) >> putStrLn (c (Q [1] [True]))

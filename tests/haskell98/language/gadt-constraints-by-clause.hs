-- each clause has its own constructor's constraints
{-# LANGUAGE GADTs #-}
module Main where
data T o where { A :: Show o => o -> T o; B :: Show o => o -> Int -> T o; C :: o -> T o }
f :: T o -> String
f (A x) = show x
f (B x n) = show (x, n)
f (C _) = "c"
g :: T o -> T o -> String
g (A x) (B y _) = show [x, y]
g (B x n) (A y) = show (x, y, n)
g _ _ = "-"
main = do
  putStrLn (h (SA (Just 3))); putStrLn (h (SB (1 :: Int) [2])); print (k (Phan 2 True))
  putStrLn (f (A 'x')); putStrLn (f (B True 3)); putStrLn (f (C ()))
  putStrLn (g (A 'x') (B 'y' 1)); putStrLn (g (B 'x' 2) (A 'y'))
data S t where { SA :: Show (t a) => t a -> S t; SB :: (Show (t a), Show a) => a -> t a -> S t }
h :: S t -> String
h (SA t) = show t
h (SB a t) = show (a, [t])
data Phan = forall a. Show a => Phan a (Fun a)
type Fun a = Bool
k :: Phan -> Bool
k (Phan _ n) = n

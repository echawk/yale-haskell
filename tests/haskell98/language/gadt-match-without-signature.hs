-- what a match gives, in bindings without a signature
{-# LANGUAGE GADTs, DataKinds #-}
module Main where
data V n a where
  VN :: V 0 a
  VC :: a -> V n a -> V 1 a
v :: V 1 Int
v = VC 3 VN
main = do
  print (case v of VC a _ -> a)
  print (case VC 'x' VN of VC a _ -> a)
  print (hd (VC (3 :: Int) VN), len (VC 'a' (VC 'b' VN)))
  print 1
data Ex where { EI :: Int -> Ex; ES :: Show a => [a] -> Ex }
hd :: V 1 a -> a
hd (VC a _) = a
len :: V n a -> Int
len VN = 0
len (VC _ r) = 1 + len r
data Exp t where { I :: Int -> Exp Int; B :: Bool -> Exp Bool; If :: Exp Bool -> Exp t -> Exp t -> Exp t; Eq :: Exp Int -> Exp Int -> Exp Bool }
eval :: Exp t -> t
eval (I n) = n
eval (B b) = b
eval (If c t e) = if eval c then eval t else eval e
eval (Eq a b) = eval a == eval b

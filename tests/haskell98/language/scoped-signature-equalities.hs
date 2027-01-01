{-# LANGUAGE TypeFamilies, UndecidableInstances #-}
-- v ~ VarOf f in a signature's context: v, in scope in the body, is VarOf f;
-- and in an instance's context, where the head has v
module Main where
class (Ord v, Show v) => IsVar v where up :: v -> v
instance IsVar Char where up = succ
class (Eq f, IsVar (VarOf f)) => Quant f where { type VarOf f; fold :: (VarOf f -> f -> r) -> r -> f -> r }
data F = A Char F | N deriving (Eq, Show)
instance Quant F where { type VarOf F = Char; fold q n f = case f of { A c g -> q c g; N -> n } }
p1 :: forall f v. (Quant f, v ~ VarOf f) => f -> String
p1 f = fold (\v g -> qu [v] g) "." f
  where qu :: [v] -> f -> String
        qu vs g = fold (\v h -> qu (v : vs) h) (foldMap show (reverse vs) ++ show (up (head vs))) g
class At a where { type V a; mk :: a -> V a }
instance At Int where { type V Int = Char; mk = toEnum . (+ 97) }
data Q v a = Q v a | B a deriving Show
class P f where { vs :: f -> String; sh :: f -> Int }
instance (At a, Show (V a), v ~ V a) => P (Q v a) where
  vs (Q v a) = show v ++ show (mk a); vs (B a) = show (mk a)
  sh _ = 1
f :: Q Char Int -> String
f = vs
main = do
  putStrLn (p1 (A 'x' (A 'y' N)))
  putStrLn (f (Q 'x' 3))
  print (sh (Q 'c' (3 :: Int)))
  putStrLn (vs (B (4 :: Int)))

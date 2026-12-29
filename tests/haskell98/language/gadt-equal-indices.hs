{-# LANGUAGE GADTs, KindSignatures #-}
-- What two GADT matches make equal: the indices p of two constructors with
-- a class context, and a variable that a constructor inside a pattern
-- refines, met by a pattern beside it.
import Data.Kind (Type)

data Zero
data Succ p
class Nat a where nat :: List b a -> Int
instance Nat Zero where nat _ = 0
instance Nat p => Nat (Succ p) where nat (Cons _ t) = 1 + nat t

data List :: Type -> Type -> Type where
  Nil  :: List a Zero
  Cons :: Nat p => a -> List a p -> List a (Succ p)

zipL :: List a l -> List b l -> List (a, b) l
zipL Nil Nil = Nil
zipL (Cons l ls) (Cons r rs) = Cons (l, r) (zipL ls rs)

toList :: List a l -> [a]
toList Nil = []
toList (Cons x xs) = x : toList xs

data V s t where
  Z :: V (t, m) t
  S :: V m t -> V (x, m) t

data Exp s t where
  IntC :: Int -> Exp s Int
  Plus :: Exp s Int -> Exp s Int -> Exp s Int
  Var  :: V s t -> Exp s t

update :: V s t -> t -> s -> s
update Z n (_, y) = (n, y)
update (S v) n (x, y) = (x, update v n y)

eval :: Exp s t -> s -> t
eval (IntC n) _ = n
eval (Plus x y) s = eval x s + eval y s
eval (Var Z) (x, _) = x
eval (Var (S v)) (_, y) = eval (Var v) y

-- the class at the index of a pattern's variable, which only the match gives
data Rec a
data Sum a b
data I a where
  Rec :: a -> I (Rec a)
  Inl :: I a -> I (Sum a b)
  Inr :: I b -> I (Sum a b)
class Size a where size :: I a -> Int
instance Show a => Size (Rec a) where size (Rec a) = length (show a)
instance (Size a, Size b) => Size (Sum a b) where
  size (Inl x) = size x
  size (Inr x) = 100 + size x

main :: IO ()
main = do
  let l = zipL (Cons 1 (Cons 2 Nil)) (Cons 'a' (Cons 'b' Nil))
  print (toList l, nat l)
  print (eval (Plus (Var Z) (Plus (IntC 1) (Var (S Z)))) (10, (20, ())))
  print (update (S Z) 'x' (True, ('y', ())))
  print (size (Inr (Inl (Rec 'c')) :: I (Sum (Rec Int) (Sum (Rec Char) (Rec Bool)))))

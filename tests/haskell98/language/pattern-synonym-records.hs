-- pattern synonyms with fields, their .., provided equalities, and sections of operators of one precedence
{-# LANGUAGE PatternSynonyms, ViewPatterns, RecordWildCards, OverloadedLists, GADTs #-}
module Main where
newtype ContT r m a = ContT { runContT :: (a -> m r) -> m r }
foo bar baz = (`runContT` bar.baz)
data Foo = Foo [Int] deriving (Show, Eq)
pattern Bar :: Foo
pattern Bar = Foo []
pattern Two :: Int -> Int -> Foo
pattern Two a b = Foo [a, b]
data Test = Test { x :: Int, y :: String } deriving Show
pattern PTest w v = Test { y = v, x = w }
pattern Tuple :: a -> b -> (a, b)
pattern Tuple{p, q} = (p, q)
g :: (Int, Int) -> Int
g Tuple{..} = p + q
h Tuple{p, ..} = q
k Tuple{q = r} = r
mk = let { p = 1; q = 'c' } in Tuple{..}
pattern Op {(+++), l, r} <- (\e -> Just ((+), e, e + 1) -> Just ((+++), l, r))
data Exp ty where { LitB :: Bool -> Exp Bool; LitI :: Int -> Exp Int }
pattern Tru :: () => b ~ Bool => Exp b
pattern Tru = LitB True
f :: Exp a -> a
f Tru = True
f (LitB b) = b
f (LitI i) = i
main = do
  runContT (ContT ($ 3)) (print . (+1))
  foo print (+1) (ContT ($ 3))
  print [case z of { Bar -> 0; Two a b -> a * b; _ -> -1 } | z <- [Bar, Two 3 4, Foo [1]]]
  print (PTest 3 "q", case Test 1 "k" of PTest a b -> (b, a))
  print (g (Tuple 3 4), h (1, 'c'), k (1, "z"), mk :: (Int, Char))
  case (5 :: Int) of Op (***) a b -> print (a *** b)
  print (f Tru, f (LitI 3), (subtract 1 . (+2) $ 5))

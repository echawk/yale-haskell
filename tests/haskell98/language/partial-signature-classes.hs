{-# LANGUAGE FlexibleContexts, PartialTypeSignatures, NamedWildCards #-}
-- what a gap needs: a class at a gap keeps it one type; constraints that the
-- signature's wildcard leaves out; names in a class's method are variables
class Foo x where
  foo :: x
instance Foo Int where
  foo = 7
class Bar _a where
  bar :: _a -> _b -> _a
instance Bar Int where
  bar :: Int -> _b -> Int
  bar x _ = x + 1
marie :: (Foo x, _) => f x
marie = pure foo
anne :: _ => f x
anne = pure foo
alpha :: _
alpha = 3
f :: _x -> _y -> _x
f a b = if b then a else a + 1
g :: a -> _ -> a
g x y = if y > 3 then x else x
h :: Int -> Int
h n = k n + round (k2 2.5)
  where k :: _ -> _
        k x = x * 2
        k2 :: _ -> _
        k2 x = x * 2
main :: IO ()
main = do
  print (marie :: Maybe Int)
  print (anne :: [Int])
  print (alpha, alpha / 2)
  print (bar (1 :: Int) 'c')
  print (f 2.5 False)
  print (g 'c' 4, g True 5)
  print (h 3)

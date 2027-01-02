-- a scoped name that an equality makes another type, where the signature's type
-- mentions what it is
module Main where
f :: forall t a b. (t ~ (a, b), Show a, Show b) => a -> b -> String
f x y = g (x, y) where
  g :: t -> String
  g (p, q) = show p ++ show q
h :: forall a b. (a ~ Int, b ~ [a]) => b -> a
h xs = k xs where { k :: b -> a; k = sum }
main = print (j (3 :: Int) (Just [1, 2])) >> putStrLn (f 'a' True) >> print (h [1,2])
class D a b where d :: a -> b -> Int
instance D Int Bool where d a b = a + fromEnum b
j :: forall s t a. (s ~ [a], t ~ Maybe s, D a Bool, D a a) => a -> t -> Int
j a t = go t where { go :: t -> Int; go Nothing = d a True; go (Just (x : xs)) = d x a + go (Just xs); go _ = 0 }
instance D Int Int where d = (*)

{-# LANGUAGE PartialTypeSignatures, NamedWildCards, ScopedTypeVariables #-}
-- a context lifts the monomorphism restriction, and what it says stays in
-- the type; a named gap scopes over the body
f :: _ => a -> String
f = show
g :: (Show a, _) => a -> _
g = \x -> (show x, x == x)
h :: _a -> _a -> _
h x y = k x
  where k :: _a -> [_a]
        k z = [z, y]
j :: (Ord a, _) => a -> a -> String
j x y = show x
main = do
  putStrLn (f 1 ++ f 'c')
  print (g 'c', g 2)
  print (h 'a' 'b', h True False)
  putStrLn (j 1 2 ++ j "a" "b")

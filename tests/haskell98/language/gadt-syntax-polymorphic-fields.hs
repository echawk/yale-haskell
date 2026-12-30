-- polymorphic fields in GADT syntax, whose variables the constructor renames
{-# LANGUAGE GADTs, RankNTypes #-}
module Main where
newtype N a b where
  Fn :: (forall xx. f xx -> g xx) -> N f g
data M a b where
  M1 :: (forall b. Show b => b -> a) -> x -> M x a
  M2 :: Eq y => (forall a. [a] -> y) -> M y y
app :: N f g -> f a -> g a
app (Fn f) = f
main = do
  print (app (Fn (\m -> case m of { Just x -> [x]; Nothing -> [] })) (Just 'c'))
  case M1 (\x -> show x ++ "!") 'c' of M1 f x -> putStrLn (f 1 ++ f True ++ [x])
  case M2 length of { M2 f -> print (f "abc" == f [()]) }

-- (x :: forall a. a -> a), and polymorphic arguments of a lambda in a branch
{-# LANGUAGE RankNTypes #-}
module Main where
f = \ (x :: forall a. a->a) -> (x True, x 'c')
g (x :: forall a. a->a) = x
h (s :: forall a. Show a => a -> String) n = s n ++ s True
checkIf :: Bool -> (forall a. a -> a) -> (Bool, Int)
checkIf b = if b then \f -> (f True, f 5) else \f -> (f False, f @Int 3)
checkCase :: Maybe Int -> (forall a. Show a => a -> String) -> (String, Int)
checkCase m | m == Just 0 = \f -> (f 'z', 0)
checkCase m = case m of
  Just n | n > 3 -> \f -> (f n, length (f True))
         | otherwise -> let k = 4 in \f -> (f k ++ f 'c', 1)
  Nothing -> \_ -> ("", 0)
main = do
  print (f id, g id 3, h show 4)
  print (f (\x -> x))
  print (checkIf True id, checkIf False id)
  print (map (\m -> checkCase m show) [Nothing, Just 0, Just 2, Just 9])

{-# LANGUAGE UndecidableInstances, MultiParamTypeClasses, TypeFamilies #-}
-- An instance with an equality on its last type is not taken while a closer
-- one may still be meant.
module Main where

newtype L f g a = L (Either (f a) (g a))

class Under f g where up :: f a -> g a
instance {-# OVERLAPPING #-} Under f f where up = id
instance (g ~ L h k, Under f h) => Under f g where up = L . Left . up

depth :: L (L [] Maybe) Maybe a -> String
depth (L (Left (L (Left xs)))) = "two under, " ++ show (length xs)
depth (L (Left (L (Right _)))) = "one under"
depth (L (Right _)) = "here"

main :: IO ()
main = do
  putStrLn (depth (up "abc"))
  putStrLn (depth (up (L (Right (Just 'x')) :: L [] Maybe Char)))
  putStrLn (depth (up (up "ab" :: L [] Maybe Char)))
  print (map negate (up [1, 2, 3 :: Int]))

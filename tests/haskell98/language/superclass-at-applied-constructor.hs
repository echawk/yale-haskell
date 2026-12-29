{-# LANGUAGE UndecidableInstances #-}
-- A superclass Sat (ctx a) of a class whose method takes a polymorphic
-- argument: at ctx = ShowD its dictionary is passed once.
module Main where

class Sat a where dict :: a
class Sat (ctx a) => Data ctx a where
  gmap :: P ctx -> (forall d. Data ctx d => d -> r) -> ctx a -> a -> r

data P c = P
data ShowD a = ShowD { run :: a -> String }

instance Sat (ShowD Int) where dict = ShowD show
instance Sat (ShowD Bool) where dict = ShowD (\b -> if b then "yes" else "no")
instance Data ShowD Int where gmap _ f _ n = f n
instance Data ShowD Bool where gmap _ f _ b = f b
instance (Data ShowD a, Data ShowD b) => Data ShowD (a, b) where
  gmap p f _ (x, y) = f x
instance (Sat (ShowD a), Sat (ShowD b)) => Sat (ShowD (a, b)) where
  dict = ShowD (\(x, y) -> run dict x ++ "," ++ run dict y)

h :: Data ShowD a => a -> String
h x = gmap (P :: P ShowD) (run dict) dict x ++ " " ++ run dict x

main :: IO ()
main = do
  putStrLn (h (3 :: Int))
  putStrLn (h True)
  putStrLn (h (4 :: Int, False))

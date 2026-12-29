{-# LANGUAGE FlexibleContexts, FlexibleInstances, UndecidableInstances, UndecidableSuperClasses, AllowAmbiguousTypes #-}
-- A superclass at P t is the instance's given one, though the superclass has
-- an instance at P Local; and a superclass C (ctx a) at ctx = T.
module Main where

class Base m where base :: m -> String
class Base m => Parsing m where parsing :: m -> String

data Local
data Other
data P t = P Int

instance Base (P Local) where base (P n) = "local " ++ show n
instance Base (P t) => Parsing (P t) where parsing p = "parsing " ++ base p

data Q t = Q Int
instance Base (Q Local) where base _ = "Q local"
instance Base (Q Other) where base _ = "Q other"
instance Base (Q t) => Parsing (Q t) where parsing p = "parsing " ++ base p

class Sat a where dict :: a
class Sat (ctx a) => Data ctx a where
  gmap :: (forall d. Text d => d -> String) -> ctx a -> a -> String

class Data ShowD a => Text a where text :: a -> String

data ShowD a = ShowD (a -> String)
instance Sat (ShowD Int) where dict = ShowD show
instance Data ShowD Int where gmap _ (ShowD g) n = g n
instance Text Int where text = show

viaDict :: forall a. Text a => a -> String
viaDict x = gmap text (dict :: ShowD a) x

main :: IO ()
main = do
  putStrLn (parsing (P 1 :: P Local))
  putStrLn (parsing (Q 1 :: Q Local))
  putStrLn (parsing (Q 1 :: Q Other))
  putStrLn (viaDict (3 :: Int))

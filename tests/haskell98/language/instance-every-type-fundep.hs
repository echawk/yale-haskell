{-# LANGUAGE UndecidableInstances, FunctionalDependencies #-}
-- An instance for every type whose context has a multi-parameter
-- constraint: its default methods use the instance itself (GHC's
-- typecheck/should_run/T5759).
class Container a b | a -> b where { make :: b -> a; get :: a -> b }
data Cont a = Cont a deriving (Show, Eq)
instance Container (Cont a) a where { make x = Cont x; get (Cont x) = x }
instance {-# OVERLAPPABLE #-} (Container a b, Num b) => Num a where
    fromInteger x = make (fromInteger x)
    x + y = make (get x + get y)
    x * y = make (get x * get y)
    negate x = make (negate (get x))
    abs = id
    signum = id
h :: Num a => a -> a
h x = x * 2 + x

class Describe a where
  describe :: a -> String
  describe _ = "something"
  twice :: a -> String
  twice x = describe x ++ "!"
instance Describe a

every :: a -> String
every x = describe x ++ twice [x]

main = do
  print (Cont (5 :: Int) - Cont 3)
  print (sum [Cont (5 :: Int), 7])
  print (h (Cont (3 :: Int)))
  print (3 + 4)
  putStrLn (every True)

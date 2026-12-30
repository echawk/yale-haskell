{-# LANGUAGE ImplicitParams, UndecidableInstances #-}
-- The dictionary of a class whose one method is a value, and an implicit
-- parameter, are computed when they are needed, if at all.
module Main (main) where

f :: (?x :: Int) => Int -> Int
f 0 = 3
f 1 = ?x
f n = f (n - 2)
{-# NOINLINE f #-}

g :: (?x :: [Int]) => Int -> [Int]
g n = take n ?x
{-# NOINLINE g #-}

class Def a where def :: a
instance Def Int where def = 7
instance Def Bool where def = error "no default"
instance (Def a, Def b) => Def (a, b) where def = (def, def)
instance Def a => Def [a] where def = repeat def

data R = R { r1 :: Int, r2 :: [R] }
instance Def R where def = R def (def : r2 def)

k :: Def a => Int -> [a]
k n = replicate n def
{-# NOINLINE k #-}

-- through a superclass and an instance's context
class Def a => Named a where { name :: a -> String; other :: a -> String }
instance Named Int where { name _ = "Int"; other = show }
instance Named Bool where { name _ = "Bool"; other = show }
instance (Def a, Named a) => Named [a] where
  name _ = "list of " ++ name (undefined :: a)
  other = concatMap other

names :: Named a => a -> String
names x = name x ++ " " ++ other x
{-# NOINLINE names #-}

data Some = forall a. (Def a, Show a) => Some a

-- a class that is its own superclass's superclass (GHC's T3731)
class Sat a where dict :: a
class Sat a => Data a where gunfold :: (forall b r. Data b => (b -> r) -> r) -> a
instance (Sat [a], Data a) => Data [a] where gunfold _ = []
class Data a => Default a where
  defaultValue :: a
  defaultValue = gunfold (\c -> c dict)
instance {-# OVERLAPPABLE #-} Default t => Sat t where dict = defaultValue
instance {-# OVERLAPPING #-} Default a => Default [a] where defaultValue = []
newtype Prop = Prop Expr
data Expr = Conj [Expr]
instance Data Expr => Data Prop where gunfold c = c Prop
instance (Data [Expr], Sat Expr) => Data Expr where gunfold c = c Conj
instance Default Expr
instance Default Prop

main :: IO ()
main = do
  print (let ?x = undefined in f 4)
  print (let ?x = [1 ..] in g 3)
  print (let ?x = 5 in f 3)
  print (k 2 :: [Int])
  print (length (k 2 :: [Bool]))
  print (map (take 2) (k 2 :: [[(Int, Int)]]))
  print (map r1 (take 3 (r2 def)))
  putStrLn (names True)
  putStrLn (names [True, False])
  case Some False of Some x -> print x
  case defaultValue of Prop (Conj es) -> print (length es)

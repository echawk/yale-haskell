-- A lambda given where a polymorphic function is wanted: its pattern's
-- signature names the type variable, which a match on an equality refines
-- (gmapT's argument, as programs that use Data write it).  A pattern
-- signature's variable is in scope in its own lambda or alternative only.
import Data.Data

both :: (forall d. Data d => d -> d) -> (Int, Integer) -> (Int, Integer)
both f (a, b) = (f a, f b)

everywhere' :: (forall a. Data a => a -> a) -> (forall a. Data a => a -> a)
everywhere' f x = f (gmapT (everywhere' f) x)

data Tree = Leaf Integer | Node Tree String Tree deriving (Show, Data)

main :: IO ()
main = do
  print (both (\ (x :: b) -> x) (1, 2))
  print (both (\ (x :: b) -> let y :: b; y = x in y) (1, 2))
  print (both (\ (x :: b) -> case eqT :: Maybe (b :~: Integer) of
                               Nothing -> x
                               Just Refl -> x * 20) (1, 2))
  print (everywhere' (\ (x :: b) -> case eqT :: Maybe (b :~: Integer) of
                                      Just Refl -> x + 1
                                      Nothing -> x)
           (Node (Leaf 1) "a" (Node (Leaf 2) "b" (Leaf 3))))
  print (everywhere' (\ x -> maybe x (\ f -> f x) (cast (map succ :: String -> String)))
           (Node (Leaf 1) "abc" (Leaf 2)))
  print (map (\ (x :: a) -> [x] :: [a]) "ab", map (\ (x :: a) -> [x] :: [a]) [True])
  print (case 'c' of (c :: t) -> [c] :: [t], case (1 :: Int) of (n :: t) -> [n] :: [t])

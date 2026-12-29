-- A signature's constraint on a variable that a GADT's constructor makes
-- equal to a list, used at the list: the instance would need Read a.
import Data.Kind (Type)

data G a where
  MkG :: Num a => a -> G [a]
  MkP :: a -> b -> G (a, b)

readMore :: Read b => G b -> String -> b
readMore (MkG n) s = n : read s
readMore (MkP _ _) s = read s

viaLet :: forall b. Read b => G b -> String -> b
viaLet (MkG n) s = let r = read s in n : r
viaLet g s = readMore g s

shown :: (Show b, Ord b) => G b -> b -> String
shown (MkG n) s = show (n : s) ++ show (s < [n])
shown (MkP a b) s = show s ++ show (s == (a, b))

main :: IO ()
main = do
  print (readMore (MkG (3 :: Int)) "[4,5]")
  print (readMore (MkP 'a' True) "('b',False)")
  print (viaLet (MkG (2.5 :: Double)) "[1]")
  putStrLn (shown (MkG (1 :: Int)) [2] ++ shown (MkP 'x' ()) ('x', ()))

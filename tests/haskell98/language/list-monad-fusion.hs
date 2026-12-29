-- The list monad's steps merged into loops: guards, singletons, appends of
-- known lists, StateT over lists, with laziness and errors as before.
import Control.Monad
import Control.Monad.Trans.Class
import Control.Monad.Trans.State

triples :: Int -> [(Int, Int, Int)]
triples n = do
  a <- [1 .. n]
  b <- [a .. n]
  c <- [b .. n]
  guard (a * a + b * b == c * c)
  return (a, b, c)

digit :: StateT [Int] [] Int
digit = do
  ds <- get
  d <- lift ds
  put (filter (/= d) ds)
  return d

sendMore :: [[Int]]
sendMore = flip evalStateT [0 .. 9] $ do
  y <- digit
  e <- digit
  d <- digit
  guard ((d + e) `mod` 10 == y)
  n <- digit
  r <- digit
  let c1 = (d + e) `div` 10
  guard ((n + r + c1) `mod` 10 == e)
  o <- digit
  let c2 = (n + r + c1) `div` 10
  guard ((e + o + c2) `mod` 10 == n)
  s <- digit
  m <- digit
  guard (s /= 0 && m == 1)
  let c3 = (e + o + c2) `div` 10
  guard ((s + m + c3) `mod` 10 == o && (s + m + c3) `div` 10 == m)
  return [s, e, n, d, m, o, r, y]

pick :: Bool -> [Int]
pick b = (if b then [1, 2] else []) ++ (let x = 3 in [x]) ++ rest ++ []
  where rest = if b then [] else [4]

recursive :: Int -> [[Int]]
recursive 0 = return []
recursive n = do { xs <- recursive (n - 1); x <- [0, 1]; when (x == 1) (guard (null xs || head xs == 0)); return (x : xs) }

data T = L | N T Int T deriving Show

main :: IO ()
main = do
  print (triples 30)
  print sendMore
  print (map pick [True, False])
  print (length (recursive 10), recursive 3)
  print (take 5 ([1 ..] >>= \ x -> guard (odd x) >> [x, -x]) :: [Int])
  print (take 2 ([1, 2, undefined] >> "a"))
  print (fst (head ([(1, undefined)] >>= \ p -> [p] ++ undefined)) :: Int)
  print (head (seq' 'a' ([1] ++ undefined)) :: Int)
  print (concat [if even x then [] else [x, x] | x <- [1 .. 6 :: Int]], [y | Just y <- [Just 1, Nothing, Just (3 :: Int)]])
  print (N (N L 1 L) 2 L)
  print (runStateT (mzero `mplus` (lift [1, 2] >>= \ x -> modify (+ x) >> return (x * 2))) 10 :: [(Int, Int)])
  where seq' a b = a `seq` b

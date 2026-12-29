-- What the source computes once is computed once: the optimizer must not
-- copy a computation into a loop or a function (YHS-6.1).  Each count is
-- of the evaluations of an argument of `count'.
import Data.IORef
import System.IO.Unsafe (unsafePerformIO)

counter :: IORef Int
counter = unsafePerformIO (newIORef 0)
{-# NOINLINE counter #-}

count :: Int -> Int
count x = unsafePerformIO (modifyIORef counter (+ 1) >> return x)
{-# NOINLINE count #-}

counted :: Show a => String -> a -> IO ()
counted what x = do
  writeIORef counter 0
  putStr (what ++ ": " ++ show x)
  n <- readIORef counter
  putStrLn (", evaluated " ++ show n)

-- the bound of an enumeration, in the loop that makes the list
bound :: [Int] -> [Int]
bound xs = [i * 2 | i <- [0 .. count (length xs) - 1]]

bound2 :: Int -> Int -> [(Int, Int)]
bound2 m n = [(i, j) | i <- [1 .. count m], j <- [i .. count n]]

-- a table of partial results, indexed by a function its elements call
table :: Int -> Int
table n = at n
  where at k = rows !! k
        rows = [row i | i <- [0 .. n]]
        row i = if i < 2 then count i else at (i - 1) + at (i - 2) + count 0

-- a comprehension bound outside the function that searches it
search :: Int -> [Int] -> [Bool]
search n = map member
  where squares = [count (i * i) | i <- [1 .. n]]
        member x = x `elem` squares

-- a filtered fold's work is done once per element
folded :: [Int] -> Int
folded xs = sum [count x | x <- xs, even x]

-- the same partial application called twice
twice :: [Int] -> (Int, Int)
twice xs = (go 1, go 2)
  where go = walk xs
        walk [] = \k -> k
        walk (y:ys) = let c = count y in \k -> walk ys (k + c)

-- a function given some of its arguments computes them once
weigh :: [Int] -> Int -> Int -> Int
weigh ws k x = sum ws * k + x
{-# NOINLINE weigh #-}

partial, operator :: [Int] -> [Int]
partial = map (weigh (map count [1 .. 3]) (count 2))
operator = map (negate . weigh (map count [1 .. 3]) 1)

-- and one whose result is another function, picked by its first
parser :: Int -> [Int] -> Int
parser 0 = \ts -> length ts
parser n = choose (parser (count (n - 1))) n
{-# NOINLINE parser #-}

choose :: ([Int] -> Int) -> Int -> [Int] -> Int
choose p n ts = if head ts > n then p ts else p (tail ts) + 1
{-# NOINLINE choose #-}

main :: IO ()
main = do
  counted "bound" (sum (bound [1 .. 50]))
  counted "bound2" (length (bound2 5 9))
  counted "table" (table 20)
  counted "search" (search 10 [1 .. 30])
  counted "folded" (folded [1 .. 10])
  counted "twice" (twice [1 .. 3])
  counted "partial" (partial [1 .. 5])
  counted "operator" (operator [1 .. 5])
  counted "parser" (map (parser 3) [[4, 1, 2, 3, 4], [0, 0, 0, 1, 2], [9, 8, 7]])
  writeIORef counter 0
  mapM_ (print . weigh (map count [1 .. 3]) 1) [1, 2, 3]
  readIORef counter >>= print

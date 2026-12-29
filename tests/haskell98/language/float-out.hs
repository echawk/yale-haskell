-- What a function computes from nothing of its own is computed once for all
-- its calls (YHS-6.5).  Each count is of the evaluations of an argument of
-- `count'; .stdout is ghc -O1's, which does the same (-ffull-laziness).
-- metamorphic: needs float
-- metamorphic: needs constant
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

-- of nothing at all: at the top level
constant :: Int -> Int
constant x = x + sum (map count [1 .. 10])
{-# NOINLINE constant #-}

-- of the function outside
outer :: Int -> [Int] -> [Int]
outer n xs = map (\x -> x * length (filter (< n) (map count xs))) xs
{-# NOINLINE outer #-}

-- in a loop, on one side of an if
loop :: Int -> Int -> Int
loop n k = go 0 0
  where
    go i acc
      | i == n = acc
      | even i = go (i + 1) (acc + product (map count [1 .. k]))
      | otherwise = go (i + 1) (acc - 1)
{-# NOINLINE loop #-}

-- of a variable between the two functions
between :: Int -> [Int] -> [[Int]]
between n xs = [[x * y + count (x + n) | y <- xs] | x <- xs]
{-# NOINLINE between #-}

-- never needed, so never computed
unneeded :: Int -> Int
unneeded x = if x > 100 then x + div 1 (count 0) else x
{-# NOINLINE unneeded #-}

-- two expressions, one within the other
nested :: Int -> [Int] -> Int
nested n = foldr (\x r -> x + maximum (n : map (+ sum (map count [1 .. n])) [1, 2]) + r) 0
{-# NOINLINE nested #-}

main :: IO ()
main = do
  counted "constant" (sum (map constant [1 .. 100]))
  counted "outer" (outer 3 [1 .. 6])
  counted "loop" (loop 20 5)
  counted "between" (between 2 [1 .. 4])
  counted "unneeded" (sum (map unneeded [1 .. 50]))
  counted "nested" (nested 4 [1 .. 30])

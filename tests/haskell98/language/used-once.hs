-- Functions that a module does not export: those called once are inlined
-- (backend/usage.mumble), those that nothing calls are dropped.  What they
-- do stays as it is: the order of effects, sharing, and laziness.
module Main (main, exported) where
import Debug.Trace (trace)
import System.IO

unused :: Int -> Int
unused x = alsoUnused (x + 1)

alsoUnused :: Int -> Int
alsoUnused x = unused (x - 1)

-- called once, from a function called often: its constant part is computed
-- at most once
stage :: Int -> Int -> Int
stage n x = n + table !! (x `mod` 10)

table :: [Int]
table = trace "table" (map (* 3) [1 .. 10])

loop :: Int -> Int -> Int
loop 0 acc = acc
loop n acc = loop (n - 1) $! (stage acc n `mod` 1000)

-- called once, with an argument that it does not use
constant :: Int -> Int -> Int
constant x _ = x * 2

-- called once, not with all of its arguments
partial :: Int -> Int -> Int -> Int
partial a b c = a * 100 + b * 10 + c

-- one inside the other
outer, middle, inner :: Int -> [Int]
outer n = 0 : middle (n + 1)
middle n = n : inner (n * 2)
inner n = [n, n + 1]

-- recursive, called once from outside
count :: [a] -> Int
count [] = 0
count (_ : xs) = 1 + count xs

exported :: Int -> Int
exported x = wrapped x + 1

wrapped :: Int -> Int
wrapped x = x * 7

main :: IO ()
main = do
  hSetBuffering stdout LineBuffering
  print (loop 100 0)
  print (constant 21 (error "not needed"))
  print (map (partial 1 2) [3, 4, 5])
  print (outer 5)
  print (count "used once")
  print (exported 6)

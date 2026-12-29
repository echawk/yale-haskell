module Main where
-- A recursive where whose strict variables need others bound further on.
import System.Environment (getArgs)

scale :: Int -> Int -> Int -> (Int, Int)
scale lo p n
  | n > p * 100 = scale lo (p + 1) (n `div` 2)
  | n < lo      = scale lo p (n + 7)
  | otherwise   = (n, p)
{-# NOINLINE scale #-}

-- lo and p are cheap once the arguments are known; both m and e force the
-- pair, whose value needs them.
go :: Int -> Int
go x = m * 1000 + e
  where m      = fst pr
        pr     = scale lo p (x + lo)
        lo     = (d + 3 - 1) - d
        p      = max (x - d) lo
        e      = snd pr
        d      = 5

-- The strict pair is given a thunk and a function that use what follows.
go2 :: Int -> Int -> Int
go2 x y = a + b
  where a      = fst q
        q      = pick (x > y) (\z -> z + lo) (hi * 2, lo - 1)
        lo     = min x y + k
        hi     = max x y - k
        b      = snd q
        k      = y - 1

pick :: Bool -> (Int -> Int) -> (Int, Int) -> (Int, Int)
pick True  f (a, b) = (f a, f b)
pick False f (a, b) = (f b, a)
{-# NOINLINE pick #-}

-- Lazily circular: fine.
go3 :: Int -> [Int]
go3 n = take n xs
  where xs = s : ys
        ys = map (+ d) xs
        s  = d * 2
        d  = n + 1

main :: IO ()
main = do
  as <- getArgs
  let o = length as
  print (map (go . (+ o)) [0, 1, 10, 500, 12345])
  print [go2 x y | x <- [o, 4, 9], y <- [1, 5 + o]]
  print (go3 (4 + o))

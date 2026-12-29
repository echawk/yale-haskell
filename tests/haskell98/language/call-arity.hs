-- Folds that return a function (sum, length and foldl are such foldrs)
-- become loops with an accumulator (YHS-6.1, backend/call-arity.mumble).
import Data.List

data Shape = Circle Int | Rect Int Int

area :: Shape -> Int
area (Circle r) = 3 * r * r
area (Rect w h) = w * h

-- branches that return a function, the rest, and a call
walk :: [Int] -> Int -> Int -> Int
walk [] = \k z -> z + k
walk (x:xs) = if x > 3 then \k z -> walk xs (k + x) z else walk xs

-- mutually recursive
evens, odds :: [Int] -> Int -> Int
evens [] = \n -> n
evens (x:xs) = \n -> odds xs (n + x)
odds [] = \n -> negate n
odds (_:xs) = evens xs

main :: IO ()
main = do
  let shapes = [Circle 2, Rect 3 4, Circle 1, Rect 5 6]
  print (sum [area s | s@(Rect _ _) <- shapes])
  print (length [() | Circle r <- shapes, r > 1])
  print (sum [x * y | x <- [1 .. 30], odd x, y <- [x .. 40], even (x + y)])
  print (length [() | x <- [1 .. 40 :: Int], y <- [1 .. x], z <- [y .. x], x + y == z + 1])
  print (foldl (flip (:)) [] (filter even (map (+ 1) [1 .. 20])))
  print (foldl' (\m x -> x + 2 * m) 0 (concatMap (\x -> [x, x * 2]) [1 .. 10]))
  print (sum (takeWhile (< 100) (filter odd (map (^ 2) [1 ..]))))
  print (maximum (map length (group (sort [x `mod` 7 | x <- [1 .. 100]]))))
  print (walk [1 .. 10] 1 2, let h = walk [1 .. 5] in h 1 2 + h 3 4)
  print (evens [1 .. 9] 0, odds [1 .. 9] 0, evens [1 .. 8] 1)
  -- a bottom that only shows when the function is called
  let g = foldr (\x k n -> if x == 3 then error "three" else k (n + x)) id [1, 2, 3]
  print (g `seq` "not called")
  print (length (filter (\f -> f 1 > 2) [foldr (\x k n -> k (n + x)) id [1 .. m] | m <- [0 .. 4 :: Int]]))

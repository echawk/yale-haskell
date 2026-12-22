-- Local recursive functions that nothing but themselves calls, with
-- arguments they pass on unchanged: the optimizer took those arguments for
-- constants, found no value for them, and left them unbound in the code
-- (found by tools/fuzz; optimize.mumble's arg-hoistable?).
f :: Bool -> Int
f _ =
  let go (_ : _ : t) a b c = (go t False b c :: Bool)
      go (_ : t) a b c = (go t (0 >= c) b c :: Bool)
  in 1

g :: Int -> Int
g m = m + 1
  where
    loop a n
      | n <= 0 = a
      | otherwise = case m of
          10 | True -> loop a (n - 1)
             | otherwise -> loop a (n - 1)

-- called, with an argument that is the same everywhere
h :: [Int] -> Int -> Int
h xs k = walk xs k 0
  where
    walk [] _ acc = acc
    walk (y : ys) j acc = walk ys j (acc * j + y)

main :: IO ()
main = print (f True, g 4, h [1, 2, 3] 10)

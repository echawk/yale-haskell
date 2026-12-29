-- The scrutinee's constructor has a strict field that a let around it binds,
-- and the test on it is folded with inlining off (the fuzzer's 6200/76).
data T = A String !Int | C

f :: Int -> Bool
f n = case let v :: Int
               v = n + 2
           in A "e" v of
  A s p -> null s

g :: Int -> Int
g n = case let v = n * 2; w = C in A "e" v of
  A _ p | p > 4 -> p
  C -> 0
  _ -> 1

main :: IO ()
main = print (f 1, g 1, g 5)

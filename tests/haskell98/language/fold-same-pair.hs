-- A fold whose step builds the pair it was given: once a loop that passes
-- its own parameter on, which SBCL's compiler did not get through.
module Main where
f27 :: Int -> (Integer, Int)
f27 n28
  | n28 <= 1 = case foldl (\(x30, x31) x32 -> (x30, x31)) (if n28 == 10 then (Left 23 :: Either Integer Int, []) else (Left 9, [])) (case n28 of
                       3 -> [False, True, True]
                       n28 -> []) of
                 (Right p38, p39 : t40) -> (8, p39)
                 (n28, [p42, _]) -> (2, p42)
                 q43 -> (0, n28)
  | otherwise = (3,3)
main :: IO ()
main = print (f27 3) >> print (f27 1)

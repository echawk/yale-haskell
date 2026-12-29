-- A let or an if whose parts are cheap and cannot fail is computed at once
-- (YHS-6.11); one that can fail, or loops, waits until it is needed.
import Data.Bits
import Data.Word

prng :: Word64 -> Word64
prng w = w3
  where
    w1 = w `xor` (w `shiftL` 13)
    w2 = w1 `xor` (w1 `shiftR` 7)
    w3 = w2 `xor` (w2 `shiftL` 17)

steps :: Int -> Word64 -> Word64 -> Word64
steps 0 _ acc = acc
steps n w acc
  | even w = steps (n - 1) w' (acc + 1)
  | otherwise = steps (n - 1) w' acc
  where w' = prng w

clamp :: Int -> Int -> Int
clamp lo x = let y = if x < lo then lo else x in if y > 100 then 100 else y

pick :: Int -> Int -> Int -> Int
pick n a b
  | n == 0 = 0
  | otherwise = q
  where q = if b == 0 then 0 else a `div` b

late :: Bool -> Int -> Int -> Int
late use a b = if use then r else 7
  where
    r = let d = a `div` b in if d > 3 then d else d + 1

never :: Int -> Int -> Int
never n x = if n > 0 then n else y
  where y = let z = never n (x + 1) in if z == 0 then 1 else z

field :: (Int, Int) -> Int -> Int
field p n = if n > 0 then n else let a = fst p in if a > 0 then a else snd p

main :: IO ()
main = do
  print (steps 1000 88172645463325252 0)
  print (map (clamp 5) [-3, 5, 50, 500])
  print [pick 0 1 0, pick 1 7 0, pick 1 7 2]
  print [late False 1 0, late True 8 2, late True 2 1]
  print (never 3 undefined)
  print [field undefined 4, field (0, 9) 0, field (8, undefined) 0]
  print (length [late True 1 0, never 0 0, field undefined 0])

-- Updates of records with many fields are copies with a change: strict and
-- lazy fields, several constructors, updates inside others, a field moved.
module Main where

data R = R { a0 :: !Int, a1 :: Int, a2 :: String, a3 :: !Bool, a4 :: [Int], a5 :: Maybe Int
           , a6 :: !Double, a7 :: Char, a8 :: Int, a9 :: !Integer, a10 :: Int -> Int }
       | S { a0 :: !Int, b1 :: Int, b2 :: Int, b3 :: Int, b4 :: Int, b5 :: Int, b6 :: Int, b7 :: Int, a8 :: Int }
       | T { a8 :: Int }

data P a = P { p0, p1, p2, p3, p4, p5, p6, p7, p8 :: a } deriving (Eq, Show)

r0, s0 :: R
r0 = R 0 1 "two" True [4] (Just 5) 6 '7' (error "a8 was forced") 9 (+ 10)
s0 = S 0 1 2 3 4 5 6 7 8

sh :: R -> String
sh (R x0 x1 x2 x3 x4 x5 x6 x7 _ x9 f) = show (x0, x1, x2, x3, x4, x5, x6, x7, x9, f 1)
sh (S x0 x1 x2 x3 x4 x5 x6 x7 x8) = show [x0, x1, x2, x3, x4, x5, x6, x7, x8]
sh (T x) = show x

both :: Int -> R -> R
both n r = r { a0 = n, a8 = n + a0 r }

swapped :: P a -> P a
swapped p = P (p1 p) (p0 p) (p2 p) (p3 p) (p4 p) (p5 p) (p6 p) (p7 p) (p8 p)

fromTwo :: P a -> P a -> P a
fromTwo p q = P (p0 p) (p1 q) (p2 p) (p3 q) (p4 p) (p5 q) (p6 p) (p7 q) (p8 p)

rotated :: P a -> P a
rotated (P a b c d e f g h i) = P b c d e f g h i a

setters :: [(String, Int -> R -> R)]
setters = [("a0", \n r -> r { a0 = n }), ("a8", \n r -> r { a8 = n }), ("a1", \n r -> r { a1 = n, a10 = (* n) })]

main :: IO ()
main = do
  putStrLn (sh (r0 { a2 = "deux", a9 = 2 ^ (70 :: Int) }))
  putStrLn (sh r0)
  print (a8 (r0 { a8 = 3 }))
  mapM_ (putStrLn . sh) [both 5 s0, (both 7 r0) { a8 = 1 }]
  print [a8 (f 42 r0) | (n, f) <- setters, n == "a8"]
  putStrLn (sh (foldr (\(_, f) r -> f 3 r) r0 setters))
  let p = P 'a' 'b' 'c' 'd' 'e' 'f' 'g' 'h' 'i'
  print (swapped p)
  print (fromTwo p (fmap' succ p))
  print (rotated p)
  print (p { p3 = 'x' } == p, p { p3 = 'd' } == p)
  print (p0 (p { p0 = 1 `seq` 'z', p4 = undefined }))
  where fmap' f (P a b c d e f' g h i) = P (f a) (f b) (f c) (f d) (f e) (f f') (f g) (f h) (f i)

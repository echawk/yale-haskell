{-# LANGUAGE LambdaCase, MultiWayIf #-}
-- The messages of failed matches, missing fields and methods, and empty
-- lists (YHS-3.7).
import Control.Exception
data T = A { fa :: Int } | B { fb :: Int } deriving Show
f 1 = 2
g x | x > 5 = 1
h x = case x of { Just y -> y }
k = \(Just y) -> y
l = \case { 'a' -> 1 }
class C a where { op :: a -> Int }
instance C Int
try' :: String -> a -> IO ()
try' n x = do
  r <- try (evaluate x)
  case r of
    Left e -> putStrLn (n ++ ": " ++ message (show (e :: SomeException)))
    Right _ -> putStrLn "ok"

-- The first line, without the place it begins with (GHC's covers all the
-- equations of a function).
message :: String -> String
message s = case words (takeWhile (/= '\n') s) of
  (w : ws) | last w == ':', w /= "Prelude.head:" -> unwords (check w : ws)
  ws       -> unwords ws
  where check w | all (`elem` "0123456789:-()," ) (drop (length file) w) = "PLACE:"
                | otherwise = w
        file = "tests/haskell98/runtime-errors/failures.hs"

main = do
  try' "head" (head ([] :: [Int]))
  try' "fun" (f 3)
  try' "guard" (g 3)
  try' "case" (h Nothing)
  try' "lambda" (k Nothing)
  try' "lcase" (l 'b')
  try' "mwif" (if | False -> 1)
  try' "let" (let Just z = lookup 1 [] in z :: Int)
  try' "let2" (let (a, [b]) = (1, []) in b :: Int)
  try' "sel" (fb (A 1))
  try' "upd" ((A 1) { fb = 3 })
  try' "con" (fa (A {}))
  try' "meth" (op (1 :: Int))
  try' "assert" (assert False ())
  (do { Just x <- return Nothing; print (x :: Int) }) `catch` \e -> putStrLn ("do: " ++ message (show (e :: SomeException)))

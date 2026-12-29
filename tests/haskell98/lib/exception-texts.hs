{-# LANGUAGE MultiWayIf #-}
-- The texts of the exceptions that a failed match, a missing field and a
-- missing method raise end with a newline, as base's do.  (The places are
-- left out: columns differ.)
import Control.Exception

data R = A { a :: Int } | B { b :: Int } deriving Show
class C x where { m :: x -> Int ; n :: x -> Int }
instance C Bool where { n _ = 2 }

f :: Int -> Int
f 1 = 2

g :: Int -> Int
g x = if | x == 1 -> 2 | x == 2 -> 3

main :: IO ()
main = do
  t (\(PatternMatchFail s) -> s) (f 3)
  t (\(PatternMatchFail s) -> s) (g 3)
  t (\(PatternMatchFail s) -> s) (case 'c' of 'd' -> 1)
  t (\(RecConError s) -> s) (a (A {}))
  t (\(NoMethodError s) -> s) (m True)
  t (\(RecSelError s) -> s) (b (A 1))
  t (\e -> show (e :: SomeException)) (f 3)
 where
  t :: Exception e => (e -> String) -> Int -> IO ()
  t h v = do
    r <- try (evaluate v)
    print (either (unwords . dropWhile (/= "f") . words' . h) show r)
  words' s = "f" : [dropPlace s]
  dropPlace s = case break (== ' ') s of
    (w, r) | not (null w), last w == ':' -> r
    _ -> s

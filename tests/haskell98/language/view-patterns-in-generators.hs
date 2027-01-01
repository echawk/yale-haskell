{-# LANGUAGE ViewPatterns #-}
-- View patterns in the tuples and lists of a generator or a do statement,
-- with any expression as the function.
module Main where
import qualified Data.Map as M
import Data.Char
import Data.List (sort, stripPrefix)

data W = Bot Int | Out Int deriving Show

main :: IO ()
main = do
  let xs = [(Bot 1, [3, 2]), (Out 2, [2, 3]), (Bot 7, [1, 2])]
  print [w | (Bot w, sort -> [2, 3]) <- xs]
  print [w | (_, Bot w, (sort -> [_, b])) <- map (\(a, b) -> (b, a, b)) xs, b > 2]
  print [w | (sum -> 5, w) <- map (\(a, b) -> (b, a)) xs]
  (length -> n, ("ab" ++) -> s) <- pure ("xyz", "c")
  print (n, s)
  let m = M.fromList [(1, "a"), (2, "b")]
  print [v | (flip M.lookup m -> Just v) <- [1, 2, 3]]
  print [v | (k, flip M.lookup m -> Just v) <- [('x', 1), ('y', 3)]]
  print [v | [(+ 1) -> v, negate . (* 2) -> w] <- [[1, 2], [3]], w < 0]
  (map toUpper . reverse -> t, 3) <- pure ("abc", 3)
  putStrLn t
  let go [stripPrefix "--" -> Just o, v] = (o, v)
      go _ = ("", "")
  print (go ["--k", "v"])

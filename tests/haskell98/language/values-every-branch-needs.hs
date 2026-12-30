-- A function that always calls itself or fails fails with its own message
-- (it was taken for an endless loop), and values that every branch needs
-- are found once whichever is taken.
import Control.Exception

countdown :: Int -> Int
countdown n = if n > 0 then countdown (n - 1) else error "done"

walk :: [Int] -> Int
walk (x : xs) = walk xs
walk [] = error "end of the list"

pick :: Bool -> Int -> Int
pick c x = let y = x * 2
               z = y + 1
           in if c then y + z else z * y

data T = L Int | N T T | E

total :: Int -> T -> Int
total acc t = let next = acc + 1 in case t of
  L n -> next + n
  N a b -> total (total next a) b
  E | next > 3 -> next
    | otherwise -> next * 2

-- the branch that fails does not need y, and says why it fails
checked :: Int -> Int
checked n = let y = 100 `div` (n + 1) in if n < 0 then error "negative" else y

-- lazy still where a branch does not need it
lazyIn :: Bool -> Int -> Int
lazyIn c x = let y = error "not needed" + x in if c then y else x

main :: IO ()
main = do
  report (countdown 5)
  report (walk [1, 2, 3])
  print (pick True 3, pick False 3)
  print (total 0 (N (L 1) (N E (N (L 2) E))))
  report (checked 4)
  report (checked (-5))
  print (lazyIn False 7)
  report (lazyIn True 7)
  where report x = try (evaluate x) >>= \r -> putStrLn (either (\e -> head (lines (show (e :: ErrorCall)))) show r)

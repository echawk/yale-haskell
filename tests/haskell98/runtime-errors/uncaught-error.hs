-- An uncaught error: its message, the calls that led there and the line
-- (YHS-3.7).
import GHC.Stack

average :: HasCallStack => [Double] -> Double
average [] = error "average of no numbers"
average xs = sum xs / fromIntegral (length xs)

main :: IO ()
main = do
  print (average [1, 2, 3])
  print (average (filter (> 5) [1, 2, 3]))

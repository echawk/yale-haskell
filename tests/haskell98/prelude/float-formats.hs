import Numeric

-- showEFloat, showFFloat, showGFloat and their Alt forms at each number of
-- digits: a tie goes to the even digit, and no digits means no point
main :: IO ()
main = mapM_ line values
  where
    values = [0, 0.25, 0.35, 2.5, 3.5, 9.95, 99.5, 1234.5678, 1.0e-3, 0.15, 5.0e9, 1/0, -0.05, -2.5] :: [Double]
    line x = do
      print x
      putStrLn (unwords [showEFloat d x "" | d <- digits])
      putStrLn (unwords [showFFloat d x "" | d <- digits])
      putStrLn (unwords [showGFloat d x "" | d <- digits])
      putStrLn (unwords [showFFloatAlt d x "" | d <- digits])
      putStrLn (unwords [showGFloatAlt d x "" | d <- digits])
    digits = [Nothing, Just (-1), Just 0, Just 1, Just 2, Just 5]

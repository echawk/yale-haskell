-- Division by zero has no place, only the program's name (YHS-3.7).
main :: IO ()
main = print (10 `div` length "")

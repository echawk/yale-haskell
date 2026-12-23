-- head of an empty list says where head was used (YHS-3.7).
firstWord :: String -> String
firstWord s = head (words s)

main :: IO ()
main = do
  putStrLn (firstWord "hello world")
  putStrLn (firstWord "   ")

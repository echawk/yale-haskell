-- A case without an alternative for its value (YHS-3.7).
name :: Int -> String
name n = case n of
  1 -> "one"
  2 -> "two"

main :: IO ()
main = mapM_ (putStrLn . name) [1, 2, 3]

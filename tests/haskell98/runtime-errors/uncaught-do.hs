-- A pattern in do that does not match says where it is (YHS-3.7).
main :: IO ()
main = do
  Just x <- return (lookup 3 [(1, "one")])
  putStrLn x

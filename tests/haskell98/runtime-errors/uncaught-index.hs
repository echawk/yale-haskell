-- An index past the list's end says where the list was indexed (YHS-3.7).
main :: IO ()
main = do
  let days = ["Mon", "Tue", "Wed"]
  putStrLn (days !! 1)
  putStrLn (days !! 7)

-- undefined says where it was used (YHS-3.7).
total :: [Int] -> Int
total []       = 0
total (x : xs) = x + undefined

main :: IO ()
main = print (total [] + total [1])

-- read of a text that is not a number says where read was used (YHS-3.7).
numbers :: String -> [Int]
numbers = map read . words

main :: IO ()
main = mapM_ print (numbers "1 2 three")

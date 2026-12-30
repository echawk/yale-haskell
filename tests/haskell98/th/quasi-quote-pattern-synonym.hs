{-# LANGUAGE PatternSynonyms, QuasiQuotes #-}
-- a quasi-quote that a pattern synonym matches and builds
module Main where
import QQGen

pattern Hello :: String
pattern Hello = [str|hello world|]

pattern Tagged :: a -> (String, a)
pattern Tagged x = ([str|tag|], x)

main :: IO ()
main = do
  putStrLn Hello
  putStrLn (case "hello world" of { Hello -> "good"; _ -> "bad" })
  print (Tagged 'x')
  print [ n | Tagged n <- [Tagged 1, ("no", 2), Tagged (3 :: Int)] ]

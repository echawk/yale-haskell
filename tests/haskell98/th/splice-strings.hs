{-# LANGUAGE TemplateHaskell, OverloadedStrings, OverloadedLists, TypeApplications #-}
import Language.Haskell.TH
import Language.Haskell.TH.Syntax
import Data.String
main :: IO ()
main = do
  print $(lift ("one" :: String))
  print (concat @[] $(lift (["a\"b", "c", ""] :: [String])))
  putStrLn $(lift ("x" :: String, "y" :: String) >>= \e -> [| fst $(pure e) ++ snd $(pure e) |])
  print (length @[] $(listE (map (litE . charL) ("abc" :: String))))
  print $(lift (Just ("q" :: String)))

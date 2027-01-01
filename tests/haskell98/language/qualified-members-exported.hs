module Main where
import Prelude (print, IO, String, show, (++))
import QualifiedMembers
main :: IO ()
main = print (fmap (++ "x") (Just (fromString "a" :: String)))

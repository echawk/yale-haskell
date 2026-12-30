-- A module found by -i imports one that is beside the main file: the
-- program's search path is one for all its modules (as with GHC).
module Main where
import SearchMainUser (twiceName)
main :: IO ()
main = putStrLn twiceName

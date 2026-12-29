-- The program is what module Main exports as main, here another module's.
module Main (MainIsLib.main) where
import MainIsLib
main = putStrLn "Main's own"

-- -i a:b searches two directories, as with GHC.
import SearchA
import SearchB
main :: IO ()
main = print (fromA + fromB)

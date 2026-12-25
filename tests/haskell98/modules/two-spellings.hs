-- the directory of the imports is given again under another name: a module
-- found by both is one module
import SpellingA
import SpellingB

main :: IO ()
main = print (next (Token 1), next (Token 1) == Token 2)

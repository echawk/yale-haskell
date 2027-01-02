module Table where
import qualified Data.Map as M
import Tree

table :: M.Map Int Char
table = M.fromList (zip [size (grow n) | n <- [1 .. 3]] "abc")

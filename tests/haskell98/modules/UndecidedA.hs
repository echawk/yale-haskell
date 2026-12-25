module UndecidedA (quick, table) where

import Data.Array

-- the monomorphism restriction leaves the element type undecided here and
-- an exported use elsewhere decides only the exported one
quick, table :: Array Int Int
quick = listArray (0, 2) [10, 20, 30]
table = fmap (const (length blanks)) quick

blanks = replicate 3 nothing

nothing = Nothing

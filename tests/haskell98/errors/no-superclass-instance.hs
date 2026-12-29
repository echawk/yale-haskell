-- An instance without the superclass's.
module Main where
data T = T
instance Ord T where compare _ _ = EQ
main :: IO ()
main = print 1

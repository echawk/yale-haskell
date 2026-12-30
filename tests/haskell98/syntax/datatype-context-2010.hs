-- Datatype contexts are in the Haskell 2010 Report (4.2.1), and in GHC's
-- Haskell2010; GHC2021 is without them.
data Eq a => Set a = Set [a]
main :: IO ()
main = case Set [1,2,3::Int] of Set xs -> print xs

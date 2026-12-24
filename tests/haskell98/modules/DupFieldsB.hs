module DupFieldsB where
import DupFieldsA (P(P))
data Q = Q { name :: Int, sub :: P, size :: Int } deriving Show
mkQ n = Q n (P "inner" n) 9

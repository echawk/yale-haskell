-- two given equalities that lead from one type to another
{-# LANGUAGE GHC2021, TypeFamilies, UndecidableInstances, UndecidableSuperClasses #-}
module Main where
class HasV t where { type TV t; tv :: t -> TV t }
class Show (S f) => Sk f where { type S f; sk :: f -> S f -> String }
class (HasV (TermOf q), V q ~ TV (TermOf q)) => Q q where { type V q; type TermOf q; term :: q -> TermOf q; qv :: q -> V q }
instance HasV Int where { type TV Int = Char; tv n = toEnum (n + 97) }
instance Q [Int] where { type V [Int] = Char; type TermOf [Int] = Int; term = head; qv _ = 'q' }
instance Sk Bool where { type S Bool = Char; sk b c = show (b, c) }
g :: (Q q, Sk f, V q ~ S f) => q -> f -> String
g q f = sk f (tv (term q)) ++ sk f (qv q)
main = putStrLn (g [3, 4 :: Int] True)

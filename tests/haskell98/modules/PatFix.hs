{-# LANGUAGE PatternSynonyms #-}
module PatFix (pattern (:-), pattern (:+), E(.., P2), pattern Sub) where
pattern (:+) a b = (a, b)
infixl 6 :+
pattern a :- b = (a, b)
infixr 5 :-
data E = V Int | E `Pl` E deriving Show
pattern P2 a b = Pl a b
infixr 5 `P2`
pattern Sub a b = (a, b)
infixl 7 `Sub`

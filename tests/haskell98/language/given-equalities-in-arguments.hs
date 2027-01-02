-- equal arguments of a type family, by the given equalities
{-# LANGUAGE TypeFamilies, FlexibleContexts, MultiParamTypeClasses, FlexibleInstances, ScopedTypeVariables #-}
module Main where
class Show (TV t) => IsT t where { type TV t; tv :: t -> TV t; mk :: TV t -> t }
class IsT (TermOf a) => App a where { type TermOf a; term :: a -> TermOf a }
class (Monad m, IsT (UTerm p)) => Uni m p where
  type UTerm p
  uni :: p -> m [(TV (UTerm p), UTerm p)]
newtype C = C Char deriving Show
newtype A = A C deriving Show
newtype B = B C deriving Show
instance IsT C where { type TV C = Char; tv (C c) = c; mk = C }
instance App A where { type TermOf A = C; term (A c) = c }
instance App B where { type TermOf B = C; term (B c) = c }
instance Uni IO (A, B) where
  type UTerm (A, B) = C
  uni (A a, B b) = do { print (a, b); return [(tv a, b), (tv b, a)] }
lits :: forall a b t v m. (App a, t ~ TermOf a, App b, t ~ TermOf b, Uni m (a, b), t ~ UTerm (a, b), v ~ TV t, Show t)
     => a -> b -> m [(v, t)]
lits a b = do
  r <- uni (a, b)
  return ((tv (term a), term b) : (tv (term b), term a) : r)
main = lits (A (C 'x')) (B (C 'y')) >>= print

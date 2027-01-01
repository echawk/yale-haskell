-- a family application that reduces inside another that does not
{-# LANGUAGE TypeFamilies, ScopedTypeVariables, FlexibleContexts, UndecidableSuperClasses #-}
module Main where
import qualified Data.Set as Set
import Data.Set (Set)
class (Ord v, Show v) => IsV v where vv :: Int -> v
instance IsV Int where vv = id
instance IsV Char where vv = toEnum . (+ 97)
class (Show f, IsV (SV f)) => Skol f where { type SV f; sk :: f }
instance Skol Bool where { type SV Bool = Char; sk = True }
class (Show t, IsV (TV t), Show (Fun t)) => IsT t where
  type TV t
  type Fun t
  mkT :: TV t -> t
  fvT :: t -> Set (TV t)
data T f v = T v deriving (Show, Eq, Ord)
instance (Show f, IsV v) => IsT (T f v) where
  type TV (T f v) = v
  type Fun (T f v) = f
  mkT = T
  fvT (T v) = Set.singleton v
class (Ord a, Show a, IsT (TermOf a)) => App a where
  type TermOf a
  app :: TermOf a -> a
  terms :: a -> [TermOf a]
data At t = At t deriving (Show, Eq, Ord)
instance (IsT t, Ord t) => App (At t) where
  type TermOf (At t) = t
  app = At
  terms (At t) = [t]
class (Show fo, App (AtomOf fo)) => Form fo where
  type AtomOf fo
  atomic :: AtomOf fo -> fo
  atoms :: fo -> [AtomOf fo]
data P a = P [a] deriving (Show, Eq, Ord)
data L a = L a deriving (Show, Eq, Ord)
instance App a => Form (P a) where { type AtomOf (P a) = a; atomic a = P [a]; atoms (P a) = a }
instance App a => Form (L a) where { type AtomOf (L a) = a; atomic = L; atoms (L a) = [a] }
data Q a = Q a deriving (Show, Eq, Ord)
instance App a => Form (Q a) where { type AtomOf (Q a) = a; atomic = Q; atoms (Q a) = [a] }

loop :: (atom ~ AtomOf lit, term ~ TermOf atom, function ~ Fun term, v ~ TV term, v ~ SV function, Form lit, Ord lit, App atom, IsT term)
     => Set lit -> Set term -> [TV term] -> Int -> (Int, [v])
loop s t vs n = (n + Set.size s + length (concatMap atoms (Set.toList s)), vs ++ concatMap (Set.toList . fvT) (Set.toList t))

fv :: (Form fo) => fo -> Set (TV (TermOf (AtomOf fo)))
fv fo = Set.unions [fvT t | a <- atoms fo, t <- terms a]

gil :: forall fof atom term v function.
  (Form fof, Ord fof, Skol function, atom ~ AtomOf fof, term ~ TermOf atom, function ~ Fun term, v ~ TV term, v ~ SV function, Ord term)
  => fof -> String
gil fm =
  let (sfm :: P atom) = P (atoms fm) in
  let fvs = Set.toList (foldr (\a s -> Set.union s (fv (atomic a :: fof))) Set.empty (atoms sfm))
      ts = concatMap terms (atoms sfm) in
  show (loop (Set.fromList (map L (atoms sfm)) :: Set (L atom)) (Set.fromList ts) fvs 0)
main = putStrLn (gil (Q (At (mkT (vv 3) :: T Bool Char))))

{-# LANGUAGE GADTs, DataKinds, TypeFamilies, UndecidableInstances, PolyKinds, StandaloneKindSignatures, NoStarIsType, FunctionalDependencies, LambdaCase, EmptyCase #-}
module Main where
-- singletons style: indexed state machines, vectors, finite sets, proofs
import Data.Kind
import Data.Type.Equality
import Data.Void

data Nat = Z | S Nat
type SNat :: Nat -> Type
data SNat n where { SZ :: SNat 'Z; SS :: SNat n -> SNat ('S n) }
class KnownN (n :: Nat) where natS :: SNat n
instance KnownN 'Z where natS = SZ
instance KnownN n => KnownN ('S n) where natS = SS natS
type (+) :: Nat -> Nat -> Nat
type family a + b where { 'Z + b = b; 'S a + b = 'S (a + b) }
type (*) :: Nat -> Nat -> Nat
type family a * b where { 'Z * b = 'Z; 'S a * b = b + (a * b) }
infixl 6 +
infixl 7 *

plusZ :: SNat n -> n + 'Z :~: n
plusZ SZ = Refl
plusZ (SS n) = case plusZ n of Refl -> Refl
plusS :: SNat n -> SNat m -> n + 'S m :~: 'S (n + m)
plusS SZ _ = Refl
plusS (SS n) m = case plusS n m of Refl -> Refl
plusComm :: SNat n -> SNat m -> n + m :~: m + n
plusComm SZ m = sym (plusZ m)
plusComm (SS n) m = case (plusComm n m, plusS m n) of (Refl, Refl) -> Refl

data Vec n a where { Nil :: Vec 'Z a; (:>) :: a -> Vec n a -> Vec ('S n) a }
infixr 5 :>
instance Functor (Vec n) where { fmap _ Nil = Nil; fmap f (x :> xs) = f x :> fmap f xs }
instance Foldable (Vec n) where { foldr _ z Nil = z; foldr f z (x :> xs) = f x (foldr f z xs) }
instance Show a => Show (Vec n a) where showsPrec d v = showParen (d > 10) (showString "Vec " . showsPrec 11 (foldr (:) [] v))
instance KnownN n => Applicative (Vec n) where { pure = replicateV natS; (<*>) = zipV ($) }
replicateV :: SNat n -> a -> Vec n a
replicateV SZ _ = Nil
replicateV (SS n) a = a :> replicateV n a
zipV :: (a -> b -> c) -> Vec n a -> Vec n b -> Vec n c
zipV _ Nil Nil = Nil
zipV f (a :> as) (b :> bs) = f a b :> zipV f as bs
append :: Vec n a -> Vec m a -> Vec (n + m) a
append Nil v = v
append (x :> xs) v = x :> append xs v
lenV :: Vec n a -> SNat n
lenV Nil = SZ
lenV (_ :> v) = SS (lenV v)
snoc :: Vec n a -> a -> Vec ('S n) a
snoc v a = case plusS (lenV v) SZ of Refl -> case plusZ (lenV v) of Refl -> append v (a :> Nil)
revV :: Vec n a -> Vec n a
revV Nil = Nil
revV (x :> xs) = snoc (revV xs) x
swapV :: SNat n -> Vec (n + m) a -> SNat m -> Vec (m + n) a
swapV n v m = case plusComm n m of Refl -> let (a, b) = splitV n m v in append b a
splitV :: SNat n -> SNat m -> Vec (n + m) a -> (Vec n a, Vec m a)
splitV SZ _ v = (Nil, v)
splitV (SS n) m (x :> v) = case splitV n m v of (a, b) -> (x :> a, b)
concatV :: Vec n (Vec m a) -> Vec (n * m) a
concatV Nil = Nil
concatV (v :> vs) = append v (concatV vs)

data Fin n where { FZ :: Fin ('S n); FS :: Fin n -> Fin ('S n) }
absurdF :: Fin 'Z -> Void
absurdF = \case {}
(!) :: Vec n a -> Fin n -> a
(x :> _) ! FZ = x
(_ :> v) ! FS i = v ! i
fins :: SNat n -> Vec n (Fin n)
fins SZ = Nil
fins (SS n) = FZ :> fmap FS (fins n)

data DoorState = Opened | Closed | Locked deriving Show
type SDoor :: DoorState -> Type
data SDoor s where { SOpened :: SDoor 'Opened; SClosed :: SDoor 'Closed; SLocked :: SDoor 'Locked }
type family Step (s :: DoorState) :: DoorState where { Step 'Opened = 'Closed; Step 'Closed = 'Locked; Step 'Locked = 'Opened }
step :: SDoor s -> SDoor (Step s)
step = \case { SOpened -> SClosed; SClosed -> SLocked; SLocked -> SOpened }
class Demote k where { type Sing' k :: k -> Type; demote :: Sing' k a -> k }
instance Demote DoorState where { type Sing' DoorState = SDoor; demote = \case { SOpened -> Opened; SClosed -> Closed; SLocked -> Locked } }
period :: SDoor s -> Step (Step (Step s)) :~: s
period = \case { SOpened -> Refl; SClosed -> Refl; SLocked -> Refl }

main :: IO ()
main = do
  let v = 1 :> 2 :> 3 :> Nil; w = 4 :> 5 :> Nil
  print (append v w)
  print (revV (append v w))
  print (swapV (lenV v) (append v w) (lenV w))
  print ((,) <$> v <*> pure 'x')
  print (concatV (fmap (\x -> x :> x * 10 :> Nil) v))
  print (fmap (v !) (fins (lenV v)))
  print (demote (step (step SOpened)))
  print (demote (castWith' (period SClosed) (step (step (step SClosed)))))
 where
  castWith' :: a :~: b -> SDoor a -> SDoor b
  castWith' Refl x = x

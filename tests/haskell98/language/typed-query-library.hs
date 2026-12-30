{-# LANGUAGE PolyKinds, DeriveFunctor, TypeFamilies, DataKinds, GADTs, UndecidableInstances, ConstraintKinds, QuantifiedConstraints, RankNTypes, AllowAmbiguousTypes, FunctionalDependencies, StandaloneKindSignatures, OverloadedStrings, DefaultSignatures #-}
-- persistent/esqueleto-like entities, dependent-map, constraints' Dict and (:-), reflection, hedgehog-like generators
module Main where
import Data.Kind
import Data.Proxy
import Data.String
import Data.Type.Equality
import Data.Functor.Identity
import Data.List (intercalate)
import qualified Data.Map as M
import Unsafe.Coerce
import Control.Monad
import Data.Maybe
import Data.Bits
-- entities
data Column e t = Column String (e -> t)
class Entity e where
  data EntityField e :: Type -> Type
  type Key e :: Type
  table :: Proxy e -> String
  column :: EntityField e t -> Column e t
  key :: e -> Key e
data User = User { userId :: Int, userName :: String, userAge :: Maybe Int } deriving (Show, Eq)
data Post = Post { postId :: String, postUser :: Int, postTitle :: String } deriving (Show, Eq)
instance Entity User where
  data EntityField User t where { UserId :: EntityField User Int; UserName :: EntityField User String; UserAge :: EntityField User (Maybe Int) }
  type Key User = Int
  table _ = "users"
  column UserId = Column "id" userId
  column UserName = Column "name" userName
  column UserAge = Column "age" userAge
  key = userId
instance Entity Post where
  data EntityField Post t where { PostId :: EntityField Post String; PostUser :: EntityField Post Int; PostTitle :: EntityField Post String }
  type Key Post = String
  table _ = "posts"
  column PostId = Column "id" postId
  column PostUser = Column "user_id" postUser
  column PostTitle = Column "title" postTitle
  key = postId
class Lit a where lit :: a -> String
instance Lit Int where lit = show
instance {-# OVERLAPPING #-} Lit String where lit s = "'" ++ s ++ "'"
instance Lit a => Lit (Maybe a) where lit = maybe "NULL" lit
data Ex (es :: [Type]) t where
  (:.) :: (Entity e, In e es) => Proxy e -> EntityField e t -> Ex es t
  Val :: Lit t => t -> Ex es t
  (:==) :: (Eq t) => Ex es t -> Ex es t -> Ex es Bool
  (:<) :: Ord t => Ex es t -> Ex es t -> Ex es Bool
  (:&&) :: Ex es Bool -> Ex es Bool -> Ex es Bool
infixl 9 :.
infix 4 :==, :<
infixr 3 :&&
data Row es where { RNil :: Row '[]; (:&) :: e -> Row es -> Row (e ': es) }
infixr 5 :&
class In e es where { pick :: Row es -> e }
instance {-# OVERLAPPING #-} In e (e ': es) where pick (e :& _) = e
instance In e es => In e (f ': es) where pick (_ :& r) = pick r
sql :: forall es t. Ex es t -> String
sql ((p :: Proxy e) :. f) = case column f of Column c _ -> table p ++ "." ++ c
sql (Val v) = lit v
sql (a :== b) = sql a ++ " = " ++ sql b
sql (a :< b) = sql a ++ " < " ++ sql b
sql (a :&& b) = "(" ++ sql a ++ " AND " ++ sql b ++ ")"
ev :: Row es -> Ex es t -> t
ev r ((_ :: Proxy e) :. f) = case column f of Column _ g -> g (pick r :: e)
ev _ (Val v) = v
ev r (a :== b) = ev r a == ev r b
ev r (a :< b) = ev r a < ev r b
ev r (a :&& b) = ev r a && ev r b
from2 :: [a] -> [b] -> Ex '[a, b] Bool -> Ex '[a, b] t -> [t]
from2 as bs c s = [ev r s | a <- as, b <- bs, let r = a :& b :& RNil, ev r c]
-- dependent map
class GCompare k where gcmp :: k a -> k b -> GOrd a b
data GOrd a b where { GLT :: GOrd a b; GEQ :: GOrd a a; GGT :: GOrd a b }
data Tag a where { TInt :: Tag Int; TStr :: Tag String; TList :: Tag a -> Tag [a] }
instance GCompare Tag where
  gcmp TInt TInt = GEQ
  gcmp TInt _ = GLT
  gcmp _ TInt = GGT
  gcmp TStr TStr = GEQ
  gcmp TStr _ = GLT
  gcmp _ TStr = GGT
  gcmp (TList a) (TList b) = case gcmp a b of { GLT -> GLT; GEQ -> GEQ; GGT -> GGT }
data DMap k f = Tip | forall a. Bin (DMap k f) (k a) (f a) (DMap k f)
insert' :: GCompare k => k a -> f a -> DMap k f -> DMap k f
insert' k v Tip = Bin Tip k v Tip
insert' k v (Bin l k' v' r) = case gcmp k k' of { GLT -> Bin (insert' k v l) k' v' r; GEQ -> Bin l k v r; GGT -> Bin l k' v' (insert' k v r) }
lookup' :: GCompare k => k a -> DMap k f -> Maybe (f a)
lookup' _ Tip = Nothing
lookup' k (Bin l k' v r) = case gcmp k k' of { GLT -> lookup' k l; GEQ -> Just v; GGT -> lookup' k r }
-- constraints
data Dict c where Dict :: c => Dict c
newtype a :- b = Sub (a => Dict b)
infixr 9 :-
(\\) :: a => (b => r) -> (a :- b) -> r
r \\ Sub Dict = r
trans' :: (b :- c) -> (a :- b) -> a :- c
trans' f g = Sub (Dict \\ f \\ g)
ordList :: Ord a :- Ord [a]
ordList = Sub Dict
eqOrd :: Ord a :- Eq a
eqOrd = Sub Dict
sortable :: forall a. Ord a => [[a]] -> Bool
sortable xs = (xs == xs) \\ trans' (eqOrd @[a]) (ordList @a)
-- reflection
class Reifies s a | s -> a where reflect :: proxy s -> a
newtype Magic a r = Magic (forall (s :: Type). Reifies s a => Proxy s -> r)
reify' :: forall a r. a -> (forall (s :: Type). Reifies s a => Proxy s -> r) -> r
reify' a k = (unsafeCoerce (Magic k :: Magic a r) :: (Proxy () -> a) -> Proxy () -> r) (const a) Proxy
newtype Mod s = Mod Int deriving Show
instance Reifies s Int => Num (Mod s) where
  a@(Mod x) + Mod y = Mod ((x + y) `mod` reflect (proxyOf a))
  a - b = a + negate b
  a@(Mod x) * Mod y = Mod ((x * y) `mod` reflect (proxyOf a))
  negate a@(Mod x) = Mod (negate x `mod` reflect (proxyOf a))
  abs = id
  signum = id
  fromInteger n = r where r = Mod (fromInteger n `mod` reflect (proxyOf r))
proxyOf :: f s -> Proxy s
proxyOf _ = Proxy
-- generators
data Tree a = Tree a [Tree a] deriving Functor
newtype Gen a = Gen { runGen :: Int -> Tree a } deriving Functor
instance Applicative Gen where { pure a = Gen (\_ -> Tree a []); (<*>) = ap }
instance Monad Gen where Gen m >>= k = Gen (\s -> let (s1, s2) = split s in bindT (m s1) (\a -> runGen (k a) s2))
bindT (Tree a ts) k = let Tree b us = k a in Tree b (map (`bindT` k) ts ++ us)
split s = ((s * 1103515245 + 12345) .&. 0x7fffffff, ((s `xor` 0x5bd1e995) * 69069 + 1) .&. 0x7fffffff)
range :: Int -> Int -> Gen Int
range lo hi = Gen (\s -> go (lo + (s `shiftR` 4) `mod` (hi - lo + 1))) where go n = Tree n [go m | m <- takeWhile (/= n) (iterate (\x -> x + (n - x + 1) `div` 2) lo)]
listOf' :: Gen a -> Gen [a]
listOf' g = range 0 8 >>= \n -> replicateM n g
check :: Show a => Gen a -> (a -> Bool) -> String
check g p = go 1 7 where
  go n s | n > 100 = "ok"
         | Tree a ts <- runGen g s, not (p a) = "failed: " ++ show (shrink a ts)
         | otherwise = go (n + 1) (fst (split s))
  shrink a ts = case [t | t@(Tree b _) <- ts, not (p b)] of { (Tree b us : _) -> shrink b us; [] -> a }
main = do
  let us = [User 1 "ann" (Just 30), User 2 "bob" Nothing]; ps = [Post "p1" 1 "hello", Post "p2" 2 "yo", Post "p3" 1 "bye"]
      u = Proxy @User; p = Proxy @Post
      cond = u :. UserId :== p :. PostUser :&& Val (Just 18) :< u :. UserAge
  putStrLn (sql cond); print (from2 us ps cond (p :. PostTitle)); print (key (head us), key (head ps))
  let m = insert' (TList TInt) (Identity [1, 2]) (insert' TStr (Identity "s") (insert' TInt (Identity 3) (insert' TInt (Identity 1) Tip)))
  print (lookup' TInt m, lookup' (TList TInt) m, lookup' (TList TStr) m, fmap (length . runIdentity) (lookup' TStr m))
  print (sortable ["a", "b"])
  print (reify' (7 :: Int) (\(_ :: Proxy s) -> let Mod x = (5 * 4 + 6 - 1 :: Mod s) in x))
  putStrLn (check (listOf' (range 0 50)) (\xs -> reverse (reverse xs) == xs))
  putStrLn (check (listOf' (range 0 50)) (\xs -> sum xs < 60))

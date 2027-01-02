{-# LANGUAGE OverloadedStrings, UndecidableInstances, DerivingVia, DeriveTraversable, StandaloneKindSignatures, FunctionalDependencies, ImplicitParams #-}
module Main where
-- LogicT / unification / accumulating validation / monoids via / incremental text building
import Control.Applicative
import Control.Monad
import Control.Monad.State.Strict
import Control.Monad.Reader
import Control.Monad.Writer.Strict (runWriter, tell, Writer)
import Control.Monad.Except
import Control.Monad.RWS.Strict (RWS, runRWS)
import qualified Control.Monad.RWS.Strict as R
import Data.Foldable
import Data.Traversable
import Data.Monoid
import Data.Semigroup (Max(..), Min(..), First(..), sconcat, stimes)
import Data.List.NonEmpty (NonEmpty(..), (<|))
import qualified Data.List.NonEmpty as NE
import qualified Data.IntMap.Strict as IM
import qualified Data.Text as T
import qualified Data.Text.IO as T
import qualified Data.Text.Lazy as TL
import qualified Data.Text.Lazy.Builder as B
import qualified Data.Text.Lazy.Builder.Int as B
import Data.String
import Data.Coerce
import Data.Bifunctor
import Data.Bitraversable
import Data.Bifoldable
import Text.Printf
newtype LogicT m a = LogicT { unLogicT :: forall r. (a -> m r -> m r) -> m r -> m r }
instance Functor (LogicT m) where fmap f (LogicT g) = LogicT (\k -> g (k . f))
instance Applicative (LogicT m) where { pure a = LogicT (\k -> k a); (<*>) = ap }
instance Monad (LogicT m) where LogicT m >>= f = LogicT (\k -> m (\a -> unLogicT (f a) k))
instance Alternative (LogicT m) where { empty = LogicT (\_ z -> z); LogicT a <|> LogicT b = LogicT (\k -> a k . b k) }
instance MonadPlus (LogicT m)
instance MonadTrans LogicT where lift m = LogicT (\k z -> m >>= \a -> k a z)
instance MonadState s m => MonadState s (LogicT m) where { get = lift get; put = lift . put }
observeMany :: Monad m => Int -> LogicT m a -> m [a]
observeMany n m | n <= 0 = pure [] | otherwise = msplit' m >>= \r -> case r of { Nothing -> pure []; Just (a, m') -> (a :) <$> observeMany (n - 1) m' }
msplit' :: Monad m => LogicT m a -> m (Maybe (a, LogicT m a))
msplit' (LogicT m) = m (\a fk -> pure (Just (a, lift fk >>= reflect))) (pure Nothing)
reflect :: Maybe (a, LogicT m a) -> LogicT m a
reflect = maybe empty (\(a, m) -> pure a <|> m)
interleave' :: Monad m => LogicT m a -> LogicT m a -> LogicT m a
interleave' a b = lift (msplit' a) >>= maybe b (\(x, a') -> pure x <|> interleave' b a')
data Term = V Int | T.Text :$ [Term] deriving (Eq, Show)
type Sub = IM.IntMap Term
walk :: Sub -> Term -> Term
walk s t = case t of { V n | Just u <- IM.lookup n s -> walk s u; f :$ ts -> f :$ map (walk s) ts; _ -> t }
unify :: Term -> Term -> Sub -> Maybe Sub
unify a b s = case (walk s a, walk s b) of
  (V x, V y) | x == y -> Just s
  (V x, t) | occurs x t -> Nothing | otherwise -> Just (IM.insert x t s)
  (t, V x) -> unify (V x) t s
  (f :$ xs, g :$ ys) | f == g, length xs == length ys -> foldlM (\s' (x, y) -> unify x y s') s (zip xs ys)
  _ -> Nothing
  where { occurs x (V y) = x == y; occurs x (_ :$ ts) = any (occurs x) ts }
type K = LogicT (State (Int, Sub))
fresh :: K Term
fresh = do { (n, s) <- get; put (n + 1, s); pure (V n) }
(===) :: Term -> Term -> K ()
a === b = do { (n, s) <- get; maybe empty (\s' -> put (n, s')) (unify a b s) }
branch :: K a -> K a -> K a
branch a b = do { st <- get; interleave' a (put st >> b) }
cons x xs = ":" :$ [x, xs]; nil = "[]" :$ []
appendo :: Term -> Term -> Term -> K ()
appendo xs ys zs = branch (xs === nil >> ys === zs) (do { h <- fresh; t <- fresh; r <- fresh; xs === cons h t; zs === cons h r; appendo t ys r })
render :: Term -> B.Builder
render t = case t of { V n -> "_" <> B.decimal n; ":" :$ [x, xs] -> render x <> tail' xs; "[]" :$ [] -> "[]"; f :$ [] -> B.fromText f; f :$ ts -> B.fromText f <> B.singleton '(' <> fold (intersperse' ", " (map render ts)) <> ")" }
  where { tail' (":" :$ [x, xs]) = "," <> render x <> tail' xs; tail' ("[]" :$ []) = ""; tail' r = "|" <> render r; intersperse' s (a : b : r) = a : s : intersperse' s (b : r); intersperse' _ r = r }
newtype Validation e a = Validation (Either e a) deriving (Show, Eq, Functor, Foldable, Traversable)
instance Semigroup e => Applicative (Validation e) where { pure = Validation . Right; Validation (Left a) <*> Validation (Left b) = Validation (Left (a <> b)); Validation (Left a) <*> _ = Validation (Left a); Validation (Right f) <*> Validation r = Validation (fmap f r) }
data Stats = Stats { lo :: Min Int, hi :: Max Int, total :: Sum Int, seen :: Any } deriving (Show, Eq)
instance Semigroup Stats where Stats a b c d <> Stats a' b' c' d' = Stats (a <> a') (b <> b') (c <> c') (d <> d')
newtype Score = Score Int deriving (Semigroup, Monoid) via (Sum Int) deriving newtype (Show, Num, Eq, Ord)
data These a b = This a | That b | These a b deriving (Show, Eq)
instance Bifunctor These where bimap = bimapDefault
instance Bifoldable These where bifoldMap = bifoldMapDefault
instance Bitraversable These where bitraverse f g t = case t of { This a -> This <$> f a; That b -> That <$> g b; These a b -> These <$> f a <*> g b }
type Interp = ReaderT Int (ExceptT String (Writer [String]))
eval :: Int -> Interp Int
eval 0 = asks (* 2)
eval n | n == 7 = throwError "seven" | otherwise = do { lift (lift (tell ["at " ++ show n])); r <- local (+ 1) (eval (n - 1)) `catchError` (\e -> 100 <$ lift (lift (tell [e]))); pure (r + n) }
logMsg :: (?verbose :: Bool) => String -> String
logMsg s = if ?verbose then "[v] " ++ s else s
main :: IO ()
main = do
  let list :: String -> Term
      list = foldr (cons . (\c -> T.singleton c :$ [])) nil
      q = do { x <- fresh; y <- fresh; appendo x y (list "abc"); (_, s) <- get; pure (walk s x, walk s y) }
  forM_ (evalState (observeMany 10 q) (0, IM.empty)) $ \(a, b) -> T.putStrLn (TL.toStrict (B.toLazyText (render a <> " ++ " <> render b)))
  let q2 = do { x <- fresh; z <- fresh; appendo x (list "z") z; (_, s) <- get; pure (walk s z) }
  mapM_ (T.putStrLn . TL.toStrict . B.toLazyText . render) (evalState (observeMany 3 q2) (0, IM.empty))
  let check' n s = Validation (if n then Right s else Left (s :| []))
  print ((,,) <$> check' True ("a" :: String) <*> check' False ("bad" :: String) <*> check' False ("worse" :: String))
  print (traverse (\x -> check' (x > 0) (show x)) [1, 2, 3], traverse (\x -> check' (x > 0) (show x)) [1, -2, -3])
  print (sconcat (fmap (\n -> Stats (Min n) (Max n) (Sum n) (Any (n == 4))) (3 :| [1, 4, 1, 5])))
  print (mconcat [Score 3, 4, 5], stimes 3 (Score 2), coerce (Score 9) + (1 :: Int))
  print (bimap length negate (These ("abc" :: String) 4), bifoldMap show show (These 1 'x'), bitraverse (\x -> [x, x + 1]) (const ("ab" :: String)) (These 1 ()))
  print (runWriter (runExceptT (runReaderT (eval 3) 10)), runWriter (runExceptT (runReaderT (eval 9) 1)))
  let (a, s, w) = runRWS (do { x <- R.ask; R.tell [x]; forM_ [1 .. x] (\i -> R.modify' (+ i)); (_, l) <- R.listen (R.tell [7]); R.censor (map negate) (R.tell l); R.gets show }) 4 (100 :: Int) in print (a, s, w :: [Int])
  let ?verbose = True in putStrLn (logMsg "hi")
  printf "%-8s|%6.2f|%04d|%x|%s\n" ("ab" :: String) (3.14159 :: Double) (42 :: Int) (255 :: Int) (show (NE.group1 (1 :| [1, 2])))
  print (mapAccumL (\acc x -> (acc + x, acc * x)) 0 [1 .. 5 :: Int], mapAccumR (\acc x -> (acc + x, acc * x)) 0 [1 .. 5 :: Int])
  print (T.splitOn ", " "a, b, c", T.breakOn "=" "k=v", T.unwords (map (T.justifyRight 4 '.') ["1", "22"]), T.foldl' (flip (:)) [] "xyz")

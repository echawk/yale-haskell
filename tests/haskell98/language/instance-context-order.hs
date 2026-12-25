{-# LANGUAGE FunctionalDependencies, FlexibleInstances, FlexibleContexts, RankNTypes, DefaultSignatures, ScopedTypeVariables, UndecidableInstances #-}
-- An instance with a multi-parameter constraint before one-parameter ones:
-- its dictionary takes them in the order of the head's variables (from the
-- shape of a parser for lists)
module Main where
import Data.Coerce
import Data.Functor.Identity
import Data.Proxy

class Newtype o n | n -> o where
  pack :: o -> n
  default pack :: Coercible o n => o -> n
  pack = coerce
  unpack :: n -> o
  default unpack :: Coercible n o => n -> o
  unpack = coerce
instance Newtype a (Identity a)

unpack' :: Newtype o n => (o -> n) -> n -> o
unpack' _ = unpack

newtype P a = P { runP :: String -> Maybe (a, String) }
instance Functor P where fmap f (P g) = P (\s -> fmap (\(a, r) -> (f a, r)) (g s))
instance Applicative P where { pure a = P (\s -> Just (a, s)); P f <*> P g = P (\s -> case f s of { Nothing -> Nothing; Just (h, r) -> case g r of { Nothing -> Nothing; Just (a, t) -> Just (h a, t) } }) }
instance Monad P where P f >>= k = P (\s -> case f s of { Nothing -> Nothing; Just (a, r) -> runP (k a) r })
class (Functor m, Applicative m, Monad m) => CP m where { ch :: (Char -> Bool) -> m Char; orElse :: m a -> m a -> m a }
instance CP P where
  ch p = P (\s -> case s of { (c:r) | p c -> Just (c, r); _ -> Nothing })
  orElse (P f) (P g) = P (\s -> maybe (g s) Just (f s))

many1 :: CP m => m a -> m [a]
many1 p = do { x <- p; xs <- orElse (many1 p) (return []); return (x:xs) }

class Parsec a where parsec :: CP m => m a
class Sep sep where
  sepShow :: Proxy sep -> String
  parseSep :: CP m => Proxy sep -> m a -> m [a]
data FSep = FSep
instance Sep FSep where
  sepShow _ = "F"
  parseSep _ p = many1 (p >>= \x -> orElse (ch (== ' ') >> return x) (return x))

newtype List sep b a = List { getList :: [a] }
alaList :: sep -> [a] -> List sep (Identity a) a
alaList _ = List
instance Newtype [a] (List sep w a)

instance (Newtype a b, Sep sep, Parsec b) => Parsec (List sep b a) where
  parsec = pack . map (unpack :: b -> a) <$> parseSep (Proxy :: Proxy sep) parsec
instance Parsec a => Parsec (Identity a) where parsec = Identity <$> parsec

newtype Path from to = Path String deriving Show
instance Parsec (Path f t) where parsec = Path <$> many1 (ch (/= ' '))
data Pkg
data Lic
newtype Compat = Compat { getCompat :: [Path Pkg Lic] } deriving Show
instance Newtype [Path Pkg Lic] Compat
instance Parsec Compat where
  parsec = orElse emptyToken (Compat . unpack' (alaList FSep) <$> parsec)
    where emptyToken = ch (== '!') >> return (Compat [])

main :: IO ()
main = do
  print (fmap (getCompat . fst) (runP parsec "a b cc"))
  print (fmap (getCompat . fst) (runP parsec "!"))

{-# LANGUAGE TypeFamilies, FunctionalDependencies, GADTs, DataKinds #-}
module Main where
import Data.Proxy
import Data.Kind

class Coll c where { type Elem c; insert :: Elem c -> c -> c; empty :: c; toL :: c -> [Elem c] }
instance Coll [a] where { type Elem [a] = a; insert = (:); empty = []; toL = id }

class Monad m => MonadSt s m | m -> s where { getS :: m s; putS :: s -> m (); stateS :: (s -> (a, s)) -> m a }
newtype St s a = St { runSt :: s -> (a, s) }
instance Functor (St s) where fmap f (St g) = St (\s -> let (a, t) = g s in (f a, t))
instance Applicative (St s) where { pure a = St (\s -> (a, s)); St f <*> St g = St (\s -> let { (h, t) = f s; (a, u) = g t } in (h a, u)) }
instance Monad (St s) where St g >>= k = St (\s -> let (a, t) = g s in runSt (k a) t)
instance MonadSt s (St s) where { getS = St (\s -> (s, s)); putS s = St (const ((), s)); stateS = St }

data Any1 = forall a b. (Show a, MonadShow a b) => Any1 a (b -> Int)
class MonadShow a b | a -> b where { conv :: a -> b }
instance MonadShow Int Int where conv = (+ 1)

data Tagged (t :: k) a where { Tag :: Show a => Proxy t -> a -> Tagged t a }
class Named (t :: k) where { nameOf :: Proxy t -> String }
instance Named Int where nameOf _ = "Int"
instance Named Maybe where nameOf _ = "Maybe"

tick :: (Num s, MonadSt s m) => m s
tick = do { s <- getS; putS (s + 1); pure s }

both :: (Elem c ~ e, Coll c, Elem d ~ e, Coll d) => c -> d -> [e]
both c d = toL c ++ toL d

main :: IO ()
main = do
  print (toL (insert 'a' (empty :: String)))
  print (runSt (tick >> tick >> stateS (\s -> (s * 2, s))) (5 :: Int))
  case Any1 (3 :: Int) (* 10) of Any1 a f -> print (a, f (conv a))
  putStrLn (nameOf (Proxy :: Proxy Int) ++ nameOf (Proxy :: Proxy Maybe))
  case Tag (Proxy :: Proxy 'True) 'x' of Tag _ a -> print a
  print (both "ab" "cd")

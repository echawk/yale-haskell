{-# LANGUAGE MonadComprehensions, ApplicativeDo, DerivingStrategies #-}
-- a pattern that fails in a do block calls the monad's own fail
module Main where
import Control.Exception
import Control.Monad
import Control.Monad.Trans.Class
import Control.Monad.Trans.Except
import Control.Monad.Trans.Maybe
import Control.Monad.Trans.Reader
import Control.Monad.Trans.State
newtype P a = P (Either String a) deriving (Functor, Show)
instance Applicative P where { pure = P . Right; (<*>) = ap }
instance Monad P where P (Left e) >>= _ = P (Left e); P (Right a) >>= f = f a
instance MonadFail P where fail s = P (Left ("mine: " ++ unwords (take 6 (words s))))
newtype App a = App (ReaderT Int IO a) deriving newtype (Functor, Applicative, Monad, MonadFail)
firstOf :: MonadFail m => m [a] -> m a
firstOf m = do { (x : _) <- m; pure x }
both :: P (Maybe Int) -> P (Maybe Int) -> P Int
both a b = do { Just x <- a; Just y <- b; pure (x + y) }
main :: IO ()
main = do
  print (firstOf (P (Right "")), firstOf (P (Right "ab")))
  print (firstOf (Just ""), firstOf ["", "xy", "z"])
  print (both (pure (Just 1)) (pure Nothing), both (pure (Just 1)) (pure (Just 2)))
  print (runStateT (do { Just x <- pure (Nothing :: Maybe Int); pure x }) 'c' :: Maybe (Int, Char))
  print =<< runMaybeT (do { Just x <- pure (Nothing :: Maybe Int); pure x })
  print (runExceptT (do { Just x <- lift [Nothing, Just 3]; pure x }) :: [Either Int Int])
  print [x | Just x <- P (Right (Nothing :: Maybe Int))]
  let App r = do { Just x <- pure (Nothing :: Maybe Int); pure x }
  e <- try (runReaderT r 0)
  putStrLn (either (\x -> unwords (take 8 (words (show (x :: IOException))))) show e)
  n <- pure (Nothing :: Maybe Int)
  print n

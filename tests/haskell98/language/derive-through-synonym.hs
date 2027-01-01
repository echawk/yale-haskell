{-# LANGUAGE GeneralizedNewtypeDeriving #-}
-- A newtype of a type synonym that takes the last parameter, deriving
-- multi-parameter classes.
module Main where
import Control.Monad.Reader
import Control.Monad.State
type M a = ReaderT Int (State Int) a
newtype T a = T (M a) deriving (Functor, Applicative, Monad, MonadReader Int, MonadState Int)
run :: T a -> (a, Int)
run (T m) = runState (runReaderT m 5) 1
main = print (run (do { x <- ask; modify (+ x); y <- get; local (* 2) (asks (+ y)) }))

-- a constraint on an application of a hidden type
{-# LANGUAGE GADTs, RankNTypes #-}
module Main where
class MT t where lft :: Monad m => m a -> t m a
data Bar m = forall t. (MT t, Monad (t m)) => Bar (t m () -> m ()) (t m Int)
prog :: (MT t, Monad (t IO)) => a -> t IO ()
prog x = lft (print 1)
r1 :: Bar IO -> IO ()
r1 b = case b of Bar run op -> run (prog op)
r2 :: Monad m => Bar m -> m ()
r2 (Bar run op) = run (op >> return ())
newtype F = F (forall m. Monad m => Bar m)
r3 :: F -> IO ()
r3 (F b) = case b of Bar run op -> run (prog op)
main = print 1

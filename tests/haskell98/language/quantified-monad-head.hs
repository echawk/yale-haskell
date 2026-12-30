{-# LANGUAGE QuantifiedConstraints #-}
module Main where
class (forall m. Monad m => Monad (t m)) => MT t where lft :: Monad m => m a -> t m a
newtype St s m a = St { runSt :: s -> m (a, s) }
instance Monad m => Functor (St s m) where fmap f (St g) = St (\s -> g s >>= \(a, s') -> pure (f a, s'))
instance Monad m => Applicative (St s m) where { pure a = St (\s -> pure (a, s)); St f <*> St g = St (\s -> do { (h, s1) <- f s; (a, s2) <- g s1; pure (h a, s2) }) }
instance Monad m => Monad (St s m) where St m >>= f = St (\s -> m s >>= \(a, s') -> runSt (f a) s')
instance MT (St s) where lft m = St (\s -> m >>= \a -> pure (a, s))
-- Applicative and Functor of t m come from the superclass's Monad (t m)
twice, thrice :: (MT t, Monad m) => m Int -> t m Int
twice m = do { a <- lft m; b <- lft m; pure (a + b) }
thrice m = (+) <$> fmap (* 2) (lft m) <*> lft m
direct :: ((forall m. Monad m => Monad (t m)), Monad m) => (m Int -> t m Int) -> m Int -> t m Int
direct up m = up m >>= \a -> pure (a + 1)
main = do
  runSt (twice (pure 4)) 'c' >>= print
  runSt (thrice (pure 4)) 'd' >>= print
  runSt (direct lft (pure 4)) 'e' >>= print

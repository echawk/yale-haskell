-- Control.Monad.Catch.Pure (exceptions): exceptions without IO, as a
-- transformer.
module Control.Monad.Catch.Pure (
    CatchT(CatchT, runCatchT), Catch, runCatch, mapCatchT,
    module Control.Monad.Catch
  ) where

import PreludeModern
import Control.Monad (MonadPlus(..), liftM, ap)
import Control.Monad.Catch
import Control.Monad.Fix (MonadFix(..))
import Control.Monad.IO.Class (MonadIO(..))
import Control.Monad.Trans.Class (MonadTrans(..))
import Data.Functor.Identity (Identity(runIdentity))
import Control.Monad.RWS.Class
import Prelude hiding (foldr)

newtype CatchT m a = CatchT { runCatchT :: m (Either SomeException a) }

type Catch = CatchT Identity

runCatch :: Catch a -> Either SomeException a
runCatch = runIdentity . runCatchT

mapCatchT :: (m (Either SomeException a) -> n (Either SomeException b)) -> CatchT m a -> CatchT n b
mapCatchT f m = CatchT (f (runCatchT m))

instance Monad m => Functor (CatchT m) where
  fmap f (CatchT m) = CatchT (liftM (fmap f) m)
instance Monad m => Applicative (CatchT m) where
  pure a = CatchT (return (Right a))
  (<*>) = ap
instance Monad m => Monad (CatchT m) where
  return = pure
  CatchT m >>= k = CatchT (m >>= \ea -> case ea of
    Left e -> return (Left e)
    Right a -> runCatchT (k a))
instance Monad m => MonadFail (CatchT m) where
  fail = CatchT . return . Left . toException . userError
instance MonadFix m => MonadFix (CatchT m) where
  mfix f = CatchT (mfix (\a -> runCatchT (f (case a of
    Right r -> r
    _ -> error "empty mfix argument"))))
instance Monad m => Alternative (CatchT m) where
  empty = mzero
  (<|>) = mplus
instance Monad m => MonadPlus (CatchT m) where
  mzero = CatchT (return (Left (toException (userError ""))))
  mplus (CatchT m) (CatchT n) = CatchT (m >>= \ea -> case ea of
    Left _ -> n
    Right a -> return (Right a))
instance MonadTrans CatchT where
  lift m = CatchT (liftM Right m)
instance MonadIO m => MonadIO (CatchT m) where
  liftIO m = CatchT (liftM Right (liftIO m))
instance Monad m => MonadThrow (CatchT m) where
  throwM = CatchT . return . Left . toException
instance Monad m => MonadCatch (CatchT m) where
  catch (CatchT m) c = CatchT (m >>= \ea -> case ea of
    Left e -> case fromException e of
      Just e' -> runCatchT (c e')
      Nothing -> return (Left e)
    Right a -> return (Right a))

-- exceptions' other instances
instance Monad m => MonadMask (CatchT m) where
  mask a = a id
  uninterruptibleMask a = a id
  generalBracket acquire release use = CatchT (do
    eresource <- runCatchT acquire
    case eresource of
      Left e -> return (Left e)
      Right resource -> do
        eb <- runCatchT (use resource)
        case eb of
          Left e -> runCatchT (do
            _ <- release resource (ExitCaseException e)
            throwM e)
          Right b -> runCatchT (do
            c <- release resource (ExitCaseSuccess b)
            return (b, c)))
instance MonadReader e m => MonadReader e (CatchT m) where
  ask = lift ask
  local f (CatchT m) = CatchT (local f m)
  reader f = lift (reader f)
instance MonadState s m => MonadState s (CatchT m) where
  get = lift get
  put s = lift (put s)
  state f = lift (state f)
instance MonadWriter w m => MonadWriter w (CatchT m) where
  writer aw = lift (writer aw)
  tell w = lift (tell w)
  listen m = CatchT (listen (runCatchT m) >>= \(a, w) -> return (fmap (\r -> (r, w)) a))
  pass m = CatchT (pass (runCatchT m >>= \a -> return (case a of
    Left l -> (Left l, id)
    Right (r, f) -> (Right r, f))))
instance MonadRWS r w s m => MonadRWS r w s (CatchT m)
instance Foldable m => Foldable (CatchT m) where
  foldMap f (CatchT m) = foldMap (foldMapEither f) m
    where foldMapEither g (Right a) = g a
          foldMapEither _ (Left _) = mempty
instance (Monad m, Traversable m) => Traversable (CatchT m) where
  traverse f (CatchT m) = CatchT <$> traverse (traverseEither f) m
    where traverseEither g (Right a) = Right <$> g a
          traverseEither _ (Left e) = pure (Left e)

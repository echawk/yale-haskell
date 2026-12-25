-- Control.Monad.Writer.Class (mtl): MonadWriter, with instances for the
-- transformers' monads.
module Control.Monad.Writer.Class (
    MonadWriter(writer, tell, listen, pass), listens, censor
  ) where

import PreludeModern
import Control.Monad.Trans.Class
import qualified Control.Monad.Trans.Writer.Lazy as W
import Control.Monad.Trans.Writer.Lazy (WriterT)
import qualified Control.Monad.Trans.State.Lazy as Lazy
import qualified Control.Monad.Trans.State.Strict as Strict
import Control.Monad.Trans.Reader (ReaderT(ReaderT), runReaderT)
import Control.Monad.Trans.Maybe (MaybeT(MaybeT), runMaybeT)
import qualified Control.Monad.Trans.RWS.Lazy as RWSL
import qualified Control.Monad.Trans.RWS.Strict as RWSS
import qualified Control.Monad.Trans.Writer.Strict as WS
import Control.Monad.Trans.Except (ExceptT(ExceptT), runExceptT)
import Control.Monad.Trans.Identity (IdentityT(IdentityT), runIdentityT)

class (Monoid w, Monad m) => MonadWriter w m | m -> w where
  writer :: (a, w) -> m a
  tell   :: w -> m ()
  listen :: m a -> m (a, w)
  pass   :: m (a, w -> w) -> m a
  -- mtl's defaults: writer, or tell
  writer ~(a, w) = tell w >> return a
  tell w = writer ((), w)

listens :: MonadWriter w m => (w -> b) -> m a -> m (a, b)
listens f m = listen m >>= \(a, w) -> return (a, f w)

censor :: MonadWriter w m => (w -> w) -> m a -> m a
censor f m = pass (m >>= \a -> return (a, f))

instance (Monoid w, Monad m) => MonadWriter w (WriterT w m) where
  writer = W.writer
  tell = W.tell
  listen = W.listen
  pass = W.pass

instance (Monad m, MonadWriter w m) => MonadWriter w (ReaderT r m) where
  writer aw = lift (writer aw)
  tell w = lift (tell w)
  listen m = ReaderT (\r -> listen (runReaderT m r))
  pass m = ReaderT (\r -> pass (runReaderT m r))

instance (Monad m, MonadWriter w m) => MonadWriter w (Lazy.StateT s m) where
  writer aw = lift (writer aw)
  tell w = lift (tell w)
  listen m = Lazy.StateT (\s -> listen (Lazy.runStateT m s) >>= \((a, s'), w) ->
                                return ((a, w), s'))
  pass m = Lazy.StateT (\s -> pass (Lazy.runStateT m s >>= \((a, f), s') ->
                                    return ((a, s'), f)))

instance (Monad m, MonadWriter w m) => MonadWriter w (Strict.StateT s m) where
  writer aw = lift (writer aw)
  tell w = lift (tell w)
  listen m = Strict.StateT (\s -> listen (Strict.runStateT m s) >>= \((a, s'), w) ->
                                  return ((a, w), s'))
  pass m = Strict.StateT (\s -> pass (Strict.runStateT m s >>= \((a, f), s') ->
                                      return ((a, s'), f)))

instance (Monad m, MonadWriter w m) => MonadWriter w (MaybeT m) where
  writer aw = lift (writer aw)
  tell w = lift (tell w)
  listen m = MaybeT (listen (runMaybeT m) >>= \(v, w) -> return (fmap (\a -> (a, w)) v))
  pass m = MaybeT (pass (runMaybeT m >>= \v -> return (case v of
                     Nothing -> (Nothing, id)
                     Just (a, f) -> (Just a, f))))

instance (Monoid w, Monad m) => MonadWriter w (RWSL.RWST r w s m) where
  writer = RWSL.writer
  tell = RWSL.tell
  listen = RWSL.listen
  pass = RWSL.pass

instance (Monoid w, Monad m) => MonadWriter w (RWSS.RWST r w s m) where
  writer = RWSS.writer
  tell = RWSS.tell
  listen = RWSS.listen
  pass = RWSS.pass

instance (Monoid w, Monad m) => MonadWriter w (WS.WriterT w m) where
  writer = WS.writer
  tell = WS.tell
  listen = WS.listen
  pass = WS.pass

instance (Monad m, MonadWriter w m) => MonadWriter w (ExceptT e m) where
  writer aw = lift (writer aw)
  tell w = lift (tell w)
  listen m = ExceptT (listen (runExceptT m) >>= \(v, w) -> return (fmap (\a -> (a, w)) v))
  pass m = ExceptT (pass (runExceptT m >>= \v -> return (case v of
                     Left e -> (Left e, id)
                     Right (a, f) -> (Right a, f))))

instance (Monad m, MonadWriter w m) => MonadWriter w (IdentityT m) where
  writer aw = lift (writer aw)
  tell w = lift (tell w)
  listen m = IdentityT (listen (runIdentityT m))
  pass m = IdentityT (pass (runIdentityT m))

instance Monoid w => MonadWriter w ((,) w) where
  writer ~(a, w) = (w, a)
  tell w = (w, ())
  listen ~(w, a) = (w, (a, w))
  pass ~(w, (a, f)) = (f w, a)

-- Control.Monad.Cont.Class (mtl): MonadCont, with instances for the
-- transformers' monads.
module Control.Monad.Cont.Class (MonadCont(callCC)) where

import PreludeModern
import qualified Control.Monad.Trans.Cont as C
import Control.Monad.Trans.Cont (ContT)
import Control.Monad.Trans.Reader (ReaderT(ReaderT), runReaderT)
import qualified Control.Monad.Trans.State.Lazy as Lazy
import qualified Control.Monad.Trans.State.Strict as Strict
import Control.Monad.Trans.Except (ExceptT(ExceptT), runExceptT)
import Control.Monad.Trans.Maybe (MaybeT(MaybeT), runMaybeT)
import Control.Monad.Trans.Identity (IdentityT(IdentityT), runIdentityT)
import qualified Control.Monad.Trans.Writer.Lazy as WL
import qualified Control.Monad.Trans.Writer.Strict as WS
import qualified Control.Monad.Trans.RWS.Lazy as RL
import qualified Control.Monad.Trans.RWS.Strict as RS

class Monad m => MonadCont m where
  callCC :: ((a -> m b) -> m a) -> m a

instance MonadCont (ContT r m) where
  callCC = C.callCC

instance MonadCont m => MonadCont (ReaderT r m) where
  callCC f = ReaderT (\r -> callCC (\c -> runReaderT (f (\a -> ReaderT (\_ -> c a))) r))

instance MonadCont m => MonadCont (Lazy.StateT s m) where
  callCC f = Lazy.StateT (\s -> callCC (\c -> Lazy.runStateT (f (\a -> Lazy.StateT (\s' -> c (a, s')))) s))

instance MonadCont m => MonadCont (Strict.StateT s m) where
  callCC f = Strict.StateT (\s -> callCC (\c -> Strict.runStateT (f (\a -> Strict.StateT (\s' -> c (a, s')))) s))

instance MonadCont m => MonadCont (ExceptT e m) where
  callCC f = ExceptT (callCC (\c -> runExceptT (f (\a -> ExceptT (c (Right a))))))

instance MonadCont m => MonadCont (MaybeT m) where
  callCC f = MaybeT (callCC (\c -> runMaybeT (f (\a -> MaybeT (c (Just a))))))

instance MonadCont m => MonadCont (IdentityT m) where
  callCC f = IdentityT (callCC (\c -> runIdentityT (f (\a -> IdentityT (c a)))))

instance (Monoid w, MonadCont m) => MonadCont (WL.WriterT w m) where
  callCC f = WL.WriterT (callCC (\c -> WL.runWriterT (f (\a -> WL.WriterT (c (a, mempty))))))

instance (Monoid w, MonadCont m) => MonadCont (WS.WriterT w m) where
  callCC f = WS.WriterT (callCC (\c -> WS.runWriterT (f (\a -> WS.WriterT (c (a, mempty))))))

instance (Monoid w, MonadCont m) => MonadCont (RL.RWST r w s m) where
  callCC f = RL.RWST (\r s ->
    callCC (\c -> RL.runRWST (f (\a -> RL.RWST (\_ s' -> c (a, s', mempty)))) r s))

instance (Monoid w, MonadCont m) => MonadCont (RS.RWST r w s m) where
  callCC f = RS.RWST (\r s ->
    callCC (\c -> RS.runRWST (f (\a -> RS.RWST (\_ s' -> c (a, s', mempty)))) r s))

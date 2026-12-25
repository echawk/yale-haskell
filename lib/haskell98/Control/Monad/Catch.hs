{-# LANGUAGE RankNTypes, ExistentialQuantification, ScopedTypeVariables #-}
-- Control.Monad.Catch (exceptions): throwing, catching and masking in
-- any monad that can, with bracket and its relatives over them.
module Control.Monad.Catch (
    MonadThrow(throwM), MonadCatch(catch),
    MonadMask(mask, uninterruptibleMask, generalBracket), ExitCase(..),
    mask_, uninterruptibleMask_, catchAll, catchIOError, catchIf, catchJust,
    handle, handleAll, handleIOError, handleIf, handleJust, try, tryJust,
    onException, onError, bracket, bracket_, finally, bracketOnError,
    catches, Handler(..), Exception(..), SomeException(..)
  ) where

import PreludeModern
import Prelude hiding (catch, fail, foldr)
import qualified Control.Exception as E
import Control.Exception (Exception(..), SomeException(..), IOException)
import Control.Monad (liftM)
import Control.Monad.ST (ST)
import Control.Monad.STM (STM, throwSTM, catchSTM)
import Language.Haskell.TH.Syntax (Q)
import Control.Monad.Trans.Class (lift)
import Control.Monad.Trans.Identity (IdentityT(IdentityT, runIdentityT))
import Control.Monad.Trans.Reader (ReaderT(ReaderT, runReaderT))
import Control.Monad.Trans.Maybe (MaybeT(MaybeT, runMaybeT))
import Control.Monad.Trans.Except (ExceptT(ExceptT), runExceptT)
import Control.Monad.Trans.Cont (ContT)
import qualified Control.Monad.Trans.State.Lazy as LS
import qualified Control.Monad.Trans.State.Strict as S
import qualified Control.Monad.Trans.Writer.Lazy as LW
import qualified Control.Monad.Trans.Writer.Strict as W
import qualified Control.Monad.Trans.RWS.Lazy as LR
import qualified Control.Monad.Trans.RWS.Strict as R

class Monad m => MonadThrow m where
  throwM :: Exception e => e -> m a

class MonadThrow m => MonadCatch m where
  catch :: Exception e => m a -> (e -> m a) -> m a

-- how a generalBracket's action ended
data ExitCase a = ExitCaseSuccess a | ExitCaseException SomeException | ExitCaseAbort
  deriving Show

class MonadCatch m => MonadMask m where
  mask :: ((forall a. m a -> m a) -> m b) -> m b
  uninterruptibleMask :: ((forall a. m a -> m a) -> m b) -> m b
  generalBracket :: m a -> (a -> ExitCase b -> m c) -> (a -> m b) -> m (b, c)

instance MonadThrow [] where
  throwM _ = []
instance MonadThrow Maybe where
  throwM _ = Nothing
instance e ~ SomeException => MonadThrow (Either e) where
  throwM = Left . toException
instance e ~ SomeException => MonadCatch (Either e) where
  catch (Left e) f = case fromException e of
    Nothing -> Left e
    Just e' -> f e'
  catch x@(Right _) _ = x
instance e ~ SomeException => MonadMask (Either e) where
  mask f = f id
  uninterruptibleMask f = f id
  generalBracket acquire release use = case acquire of
    Left e -> Left e
    Right resource -> case use resource of
      Left e -> release resource (ExitCaseException e) >> Left e
      Right b -> do
        c <- release resource (ExitCaseSuccess b)
        return (b, c)

instance MonadThrow IO where
  throwM = E.throwIO
instance MonadCatch IO where
  catch = E.catch
instance MonadMask IO where
  mask = E.mask
  uninterruptibleMask = E.uninterruptibleMask
  generalBracket acquire release use = E.mask $ \unmasked -> do
    resource <- acquire
    b <- unmasked (use resource) `E.catch` \e -> do
      _ <- release resource (ExitCaseException e)
      E.throwIO (e :: SomeException)
    c <- release resource (ExitCaseSuccess b)
    return (b, c)

instance MonadThrow (ST s) where
  throwM e = E.throw e
instance MonadThrow STM where
  throwM = throwSTM
instance MonadCatch STM where
  catch = catchSTM
instance MonadThrow Q where
  throwM = fail . show

instance MonadThrow m => MonadThrow (IdentityT m) where
  throwM e = lift (throwM e)
instance MonadCatch m => MonadCatch (IdentityT m) where
  catch (IdentityT m) f = IdentityT (catch m (runIdentityT . f))
instance MonadMask m => MonadMask (IdentityT m) where
  mask a = IdentityT (mask (\u -> runIdentityT (a (\m -> IdentityT (u (runIdentityT m))))))
  uninterruptibleMask a = IdentityT (uninterruptibleMask (\u -> runIdentityT (a (\m -> IdentityT (u (runIdentityT m))))))
  generalBracket acquire release use = IdentityT (generalBracket
    (runIdentityT acquire) (\r e -> runIdentityT (release r e)) (\r -> runIdentityT (use r)))

instance MonadThrow m => MonadThrow (ReaderT r m) where
  throwM e = lift (throwM e)
instance MonadCatch m => MonadCatch (ReaderT r m) where
  catch (ReaderT m) c = ReaderT (\r -> m r `catch` \e -> runReaderT (c e) r)
instance MonadMask m => MonadMask (ReaderT r m) where
  mask a = ReaderT (\e -> mask (\u -> runReaderT (a (\m -> ReaderT (u . runReaderT m))) e))
  uninterruptibleMask a = ReaderT (\e -> uninterruptibleMask (\u -> runReaderT (a (\m -> ReaderT (u . runReaderT m))) e))
  generalBracket acquire release use = ReaderT (\r -> generalBracket
    (runReaderT acquire r) (\res e -> runReaderT (release res e) r) (\res -> runReaderT (use res) r))

-- a state is what the last action that finished left
instance MonadThrow m => MonadThrow (S.StateT s m) where
  throwM e = lift (throwM e)
instance MonadCatch m => MonadCatch (S.StateT s m) where
  catch m h = S.StateT (\s -> S.runStateT m s `catch` \e -> S.runStateT (h e) s)
instance MonadMask m => MonadMask (S.StateT s m) where
  mask a = S.StateT (\s -> mask (\u -> S.runStateT (a (\m -> S.StateT (u . S.runStateT m))) s))
  uninterruptibleMask a = S.StateT (\s -> uninterruptibleMask (\u -> S.runStateT (a (\m -> S.StateT (u . S.runStateT m))) s))
  generalBracket acquire release use = S.StateT (\s0 -> do
    ((b, _), (c, s3)) <- generalBracket
      (S.runStateT acquire s0)
      (\(resource, s1) ec -> case ec of
        ExitCaseSuccess (b, s2) -> S.runStateT (release resource (ExitCaseSuccess b)) s2
        ExitCaseException e -> S.runStateT (release resource (ExitCaseException e)) s1
        ExitCaseAbort -> S.runStateT (release resource ExitCaseAbort) s1)
      (\(resource, s1) -> S.runStateT (use resource) s1)
    return ((b, c), s3))

instance MonadThrow m => MonadThrow (LS.StateT s m) where
  throwM e = lift (throwM e)
instance MonadCatch m => MonadCatch (LS.StateT s m) where
  catch m h = LS.StateT (\s -> LS.runStateT m s `catch` \e -> LS.runStateT (h e) s)
instance MonadMask m => MonadMask (LS.StateT s m) where
  mask a = LS.StateT (\s -> mask (\u -> LS.runStateT (a (\m -> LS.StateT (u . LS.runStateT m))) s))
  uninterruptibleMask a = LS.StateT (\s -> uninterruptibleMask (\u -> LS.runStateT (a (\m -> LS.StateT (u . LS.runStateT m))) s))
  generalBracket acquire release use = LS.StateT (\s0 -> do
    ((b, _), (c, s3)) <- generalBracket
      (LS.runStateT acquire s0)
      (\(resource, s1) ec -> case ec of
        ExitCaseSuccess (b, s2) -> LS.runStateT (release resource (ExitCaseSuccess b)) s2
        ExitCaseException e -> LS.runStateT (release resource (ExitCaseException e)) s1
        ExitCaseAbort -> LS.runStateT (release resource ExitCaseAbort) s1)
      (\(resource, s1) -> LS.runStateT (use resource) s1)
    return ((b, c), s3))

instance (Monoid w, MonadThrow m) => MonadThrow (W.WriterT w m) where
  throwM e = lift (throwM e)
instance (Monoid w, MonadCatch m) => MonadCatch (W.WriterT w m) where
  catch m h = W.WriterT (W.runWriterT m `catch` \e -> W.runWriterT (h e))
instance (Monoid w, MonadMask m) => MonadMask (W.WriterT w m) where
  mask a = W.WriterT (mask (\u -> W.runWriterT (a (\m -> W.WriterT (u (W.runWriterT m))))))
  uninterruptibleMask a = W.WriterT (uninterruptibleMask (\u -> W.runWriterT (a (\m -> W.WriterT (u (W.runWriterT m))))))
  generalBracket acquire release use = W.WriterT (do
    ((b, _), (c, w123)) <- generalBracket
      (W.runWriterT acquire)
      (\(resource, w1) ec -> case ec of
        ExitCaseSuccess (b, w12) -> do
          (c, w3) <- W.runWriterT (release resource (ExitCaseSuccess b))
          return (c, mappend w12 w3)
        ExitCaseException e -> do
          (c, w3) <- W.runWriterT (release resource (ExitCaseException e))
          return (c, mappend w1 w3)
        ExitCaseAbort -> do
          (c, w3) <- W.runWriterT (release resource ExitCaseAbort)
          return (c, mappend w1 w3))
      (\(resource, w1) -> do
        (a, w2) <- W.runWriterT (use resource)
        return (a, mappend w1 w2))
    return ((b, c), w123))

instance (Monoid w, MonadThrow m) => MonadThrow (LW.WriterT w m) where
  throwM e = lift (throwM e)
instance (Monoid w, MonadCatch m) => MonadCatch (LW.WriterT w m) where
  catch m h = LW.WriterT (LW.runWriterT m `catch` \e -> LW.runWriterT (h e))
instance (Monoid w, MonadMask m) => MonadMask (LW.WriterT w m) where
  mask a = LW.WriterT (mask (\u -> LW.runWriterT (a (\m -> LW.WriterT (u (LW.runWriterT m))))))
  uninterruptibleMask a = LW.WriterT (uninterruptibleMask (\u -> LW.runWriterT (a (\m -> LW.WriterT (u (LW.runWriterT m))))))
  generalBracket acquire release use = LW.WriterT (do
    ((b, _), (c, w123)) <- generalBracket
      (LW.runWriterT acquire)
      (\(resource, w1) ec -> case ec of
        ExitCaseSuccess (b, w12) -> do
          (c, w3) <- LW.runWriterT (release resource (ExitCaseSuccess b))
          return (c, mappend w12 w3)
        ExitCaseException e -> do
          (c, w3) <- LW.runWriterT (release resource (ExitCaseException e))
          return (c, mappend w1 w3)
        ExitCaseAbort -> do
          (c, w3) <- LW.runWriterT (release resource ExitCaseAbort)
          return (c, mappend w1 w3))
      (\(resource, w1) -> do
        (a, w2) <- LW.runWriterT (use resource)
        return (a, mappend w1 w2))
    return ((b, c), w123))

instance (Monoid w, MonadThrow m) => MonadThrow (R.RWST r w s m) where
  throwM e = lift (throwM e)
instance (Monoid w, MonadCatch m) => MonadCatch (R.RWST r w s m) where
  catch m h = R.RWST (\r s -> R.runRWST m r s `catch` \e -> R.runRWST (h e) r s)
instance (Monoid w, MonadMask m) => MonadMask (R.RWST r w s m) where
  mask a = R.RWST (\r s -> mask (\u -> R.runRWST (a (\m -> R.RWST (\r' s' -> u (R.runRWST m r' s')))) r s))
  uninterruptibleMask a = R.RWST (\r s -> uninterruptibleMask (\u -> R.runRWST (a (\m -> R.RWST (\r' s' -> u (R.runRWST m r' s')))) r s))
  generalBracket acquire release use = R.RWST (\r s0 -> do
    ((b, _, _), (c, s3, w123)) <- generalBracket
      (R.runRWST acquire r s0)
      (\(resource, s1, w1) ec -> case ec of
        ExitCaseSuccess (b, s2, w12) -> do
          (c, s3, w3) <- R.runRWST (release resource (ExitCaseSuccess b)) r s2
          return (c, s3, mappend w12 w3)
        ExitCaseException e -> do
          (c, s3, w3) <- R.runRWST (release resource (ExitCaseException e)) r s1
          return (c, s3, mappend w1 w3)
        ExitCaseAbort -> do
          (c, s3, w3) <- R.runRWST (release resource ExitCaseAbort) r s1
          return (c, s3, mappend w1 w3))
      (\(resource, s1, w1) -> do
        (a, s2, w2) <- R.runRWST (use resource) r s1
        return (a, s2, mappend w1 w2))
    return ((b, c), s3, w123))

instance (Monoid w, MonadThrow m) => MonadThrow (LR.RWST r w s m) where
  throwM e = lift (throwM e)
instance (Monoid w, MonadCatch m) => MonadCatch (LR.RWST r w s m) where
  catch m h = LR.RWST (\r s -> LR.runRWST m r s `catch` \e -> LR.runRWST (h e) r s)
instance (Monoid w, MonadMask m) => MonadMask (LR.RWST r w s m) where
  mask a = LR.RWST (\r s -> mask (\u -> LR.runRWST (a (\m -> LR.RWST (\r' s' -> u (LR.runRWST m r' s')))) r s))
  uninterruptibleMask a = LR.RWST (\r s -> uninterruptibleMask (\u -> LR.runRWST (a (\m -> LR.RWST (\r' s' -> u (LR.runRWST m r' s')))) r s))
  generalBracket acquire release use = LR.RWST (\r s0 -> do
    ((b, _, _), (c, s3, w123)) <- generalBracket
      (LR.runRWST acquire r s0)
      (\(resource, s1, w1) ec -> case ec of
        ExitCaseSuccess (b, s2, w12) -> do
          (c, s3, w3) <- LR.runRWST (release resource (ExitCaseSuccess b)) r s2
          return (c, s3, mappend w12 w3)
        ExitCaseException e -> do
          (c, s3, w3) <- LR.runRWST (release resource (ExitCaseException e)) r s1
          return (c, s3, mappend w1 w3)
        ExitCaseAbort -> do
          (c, s3, w3) <- LR.runRWST (release resource ExitCaseAbort) r s1
          return (c, s3, mappend w1 w3))
      (\(resource, s1, w1) -> do
        (a, s2, w2) <- LR.runRWST (use resource) r s1
        return (a, s2, mappend w1 w2))
    return ((b, c), s3, w123))

-- (an action that gives Nothing, or Left, has ended by ExitCaseAbort)
instance MonadThrow m => MonadThrow (MaybeT m) where
  throwM = lift . throwM
instance MonadCatch m => MonadCatch (MaybeT m) where
  catch (MaybeT m) f = MaybeT (catch m (runMaybeT . f))
instance MonadMask m => MonadMask (MaybeT m) where
  mask f = MaybeT (mask (\u -> runMaybeT (f (\m -> MaybeT (u (runMaybeT m))))))
  uninterruptibleMask f = MaybeT (uninterruptibleMask (\u -> runMaybeT (f (\m -> MaybeT (u (runMaybeT m))))))
  generalBracket acquire release use = MaybeT (do
    (eb, ec) <- generalBracket
      (runMaybeT acquire)
      (\mr ec -> case mr of
        Nothing -> return Nothing
        Just resource -> case ec of
          ExitCaseSuccess (Just b) -> runMaybeT (release resource (ExitCaseSuccess b))
          ExitCaseException e -> runMaybeT (release resource (ExitCaseException e))
          _ -> runMaybeT (release resource ExitCaseAbort))
      (maybe (return Nothing) (runMaybeT . use))
    return ((,) <$> eb <*> ec))

instance MonadThrow m => MonadThrow (ExceptT e m) where
  throwM = lift . throwM
instance MonadCatch m => MonadCatch (ExceptT e m) where
  catch (ExceptT m) f = ExceptT (catch m (runExceptT . f))
instance MonadMask m => MonadMask (ExceptT e m) where
  mask f = ExceptT (mask (\u -> runExceptT (f (\m -> ExceptT (u (runExceptT m))))))
  uninterruptibleMask f = ExceptT (uninterruptibleMask (\u -> runExceptT (f (\m -> ExceptT (u (runExceptT m))))))
  generalBracket acquire release use = ExceptT (do
    (eb, ec) <- generalBracket
      (runExceptT acquire)
      (\er ec -> case er of
        Left e -> return (Left e)
        Right resource -> case ec of
          ExitCaseSuccess (Right b) -> runExceptT (release resource (ExitCaseSuccess b))
          ExitCaseException e -> runExceptT (release resource (ExitCaseException e))
          _ -> runExceptT (release resource ExitCaseAbort))
      (either (return . Left) (runExceptT . use))
    return (do { c <- ec; b <- eb; return (b, c) }))

instance MonadThrow m => MonadThrow (ContT r m) where
  throwM = lift . throwM

mask_, uninterruptibleMask_ :: MonadMask m => m a -> m a
mask_ io = mask (\_ -> io)
uninterruptibleMask_ io = uninterruptibleMask (\_ -> io)

catchAll :: MonadCatch m => m a -> (SomeException -> m a) -> m a
catchAll = catch

catchIOError :: MonadCatch m => m a -> (IOError -> m a) -> m a
catchIOError = catch

catchIf :: (MonadCatch m, Exception e) => (e -> Bool) -> m a -> (e -> m a) -> m a
catchIf f a b = a `catch` \e -> if f e then b e else throwM e

catchJust :: (MonadCatch m, Exception e) => (e -> Maybe b) -> m a -> (b -> m a) -> m a
catchJust f a b = a `catch` \e -> maybe (throwM e) b (f e)

handle :: (MonadCatch m, Exception e) => (e -> m a) -> m a -> m a
handle = flip catch

handleAll :: MonadCatch m => (SomeException -> m a) -> m a -> m a
handleAll = handle

handleIOError :: MonadCatch m => (IOError -> m a) -> m a -> m a
handleIOError = handle

handleIf :: (MonadCatch m, Exception e) => (e -> Bool) -> (e -> m a) -> m a -> m a
handleIf f = flip (catchIf f)

handleJust :: (MonadCatch m, Exception e) => (e -> Maybe b) -> (b -> m a) -> m a -> m a
handleJust f = flip (catchJust f)

try :: (MonadCatch m, Exception e) => m a -> m (Either e a)
try a = catch (Right `liftM` a) (return . Left)

tryJust :: (MonadCatch m, Exception e) => (e -> Maybe b) -> m a -> m (Either b a)
tryJust f a = catch (Right `liftM` a) (\e -> maybe (throwM e) (return . Left) (f e))

data Handler m a = forall e . Exception e => Handler (e -> m a)

instance Monad m => Functor (Handler m) where
  fmap f (Handler h) = Handler (liftM f . h)

catches :: (Foldable f, MonadCatch m) => m a -> f (Handler m a) -> m a
catches a hs = a `catch` handler
  where
    handler e = foldr probe (throwM e) hs
      where probe (Handler h) xs = maybe xs h (fromException e)

onException :: MonadCatch m => m a -> m b -> m a
onException action handler = action `catchAll` \e -> handler >> throwM e

-- (also when the action ends without a value: ExceptT's Left)
onError :: MonadMask m => m a -> m b -> m a
onError action handler = bracketOnError (return ()) (const handler) (const action)

bracket :: MonadMask m => m a -> (a -> m c) -> (a -> m b) -> m b
bracket acquire release = liftM fst . generalBracket acquire (\a _ -> release a)

bracket_ :: MonadMask m => m a -> m c -> m b -> m b
bracket_ before after action = bracket before (const after) (const action)

finally :: MonadMask m => m a -> m b -> m a
finally action finalizer = bracket_ (return ()) finalizer action

bracketOnError :: MonadMask m => m a -> (a -> m c) -> (a -> m b) -> m b
bracketOnError acquire release = liftM fst . generalBracket acquire (\a ec -> case ec of
  ExitCaseSuccess _ -> return ()
  _ -> release a >> return ())

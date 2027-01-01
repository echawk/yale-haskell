{-# LANGUAGE TypeFamilies, UndecidableInstances, DefaultSignatures, FunctionalDependencies, DataKinds, GADTs #-}
module Main where
import Control.Monad
import Control.Monad.State
import Control.Monad.Reader
import Control.Monad.Except
import Control.Monad.Writer
import qualified Data.Map as Map
import Data.IORef
-- an application's own classes, lifted through transformers by default signatures
class Monad m => MonadLog m where
  logMsg :: String -> m ()
  default logMsg :: (MonadTrans t, MonadLog n, m ~ t n) => String -> m ()
  logMsg = lift . logMsg
class Monad m => MonadKV k v m | m -> k v where
  getK :: k -> m (Maybe v)
  putK :: k -> v -> m ()
  default getK :: (MonadTrans t, MonadKV k v n, m ~ t n) => k -> m (Maybe v)
  getK = lift . getK
  default putK :: (MonadTrans t, MonadKV k v n, m ~ t n) => k -> v -> m ()
  putK k = lift . putK k
newtype Base a = Base { unBase :: ReaderT (IORef [String], IORef (Map.Map String Int)) IO a }
  deriving (Functor, Applicative, Monad, MonadIO, MonadReader (IORef [String], IORef (Map.Map String Int)))
instance MonadLog Base where logMsg s = do { (r, _) <- ask; liftIO (modifyIORef r (s :)) }
instance MonadKV String Int Base where
  getK k = asks snd >>= \r -> Map.lookup k <$> liftIO (readIORef r)
  putK k v = asks snd >>= \r -> liftIO (modifyIORef r (Map.insert k v))
instance MonadFail Base where fail s = logMsg ("fail " ++ s) >> liftIO (ioError (userError s))
instance MonadLog m => MonadLog (StateT s m)
instance MonadLog m => MonadLog (ExceptT e m)
instance (Monoid w, MonadLog m) => MonadLog (WriterT w m)
instance MonadKV k v m => MonadKV k v (StateT s m)
instance MonadKV k v m => MonadKV k v (ExceptT e m)
instance (Monoid w, MonadKV k v m) => MonadKV k v (WriterT w m)
type Full = StateT Int (ExceptT String (WriterT [Int] Base))
bump :: (MonadKV k v m, Num v, MonadLog m, Show v) => k -> m v
bump k = do { old <- getK k; let { v = maybe 1 (+ 1) old }; putK k v; logMsg ("v=" ++ show v); return v }
prog :: (MonadState Int m, MonadError String m, MonadWriter [Int] m, MonadKV String Int m, MonadLog m) => Int -> m Int
prog n = do
  xs <- replicateM n (bump "a")
  tell xs
  modify (+ sum xs)
  s <- get
  when (s > 8) $ throwError ("too much: " ++ show s)
  (b, w) <- listen (bump "b" >>= \b -> tell [100 + b] >> return b)
  tell (map negate w)
  return (b + s)
run :: Full a -> IO ()
run m = do
  l <- newIORef []; k <- newIORef (Map.fromList [("b", 7)])
  (r, w) <- runReaderT (unBase (runWriterT (runExceptT (runStateT (void m) 2)))) (l, k)
  ls <- readIORef l; ks <- readIORef k
  print r >> print w >> print (reverse ls) >> print ks
main = do
  run (prog 1)
  run (prog 3 `catchError` \e -> logMsg e >> return 0)
  run (prog 2 >> prog 2 >> prog 2)

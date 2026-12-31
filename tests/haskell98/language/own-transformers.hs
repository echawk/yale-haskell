{-# LANGUAGE DerivingVia, UndecidableInstances, FunctionalDependencies, DefaultSignatures, StandaloneDeriving, LambdaCase #-}
module Main where
-- transformers of one's own, deriving via, unliftio and resourcet styles
import Control.Exception
import Control.Monad
import Control.Monad.IO.Class
import Control.Monad.Trans.Class
import Control.Monad.Reader
import Control.Monad.State.Strict
import Control.Monad.Except
import Control.Monad.Writer.Strict
import Data.IORef
import Data.Coerce
import qualified Data.IntMap as IM
class MonadIO m => MonadUnliftIO m where withRunInIO :: ((forall a. m a -> IO a) -> IO b) -> m b
instance MonadUnliftIO IO where withRunInIO f = f id
instance MonadUnliftIO m => MonadUnliftIO (ReaderT r m) where
  withRunInIO f = ReaderT $ \r -> withRunInIO $ \run -> f (run . flip runReaderT r)
class Monad m => MonadLogger m where
  logMsg :: String -> m ()
  default logMsg :: (m ~ t n, MonadTrans t, MonadLogger n) => String -> m ()
  logMsg = lift . logMsg
instance MonadLogger m => MonadLogger (StateT s m)
instance MonadLogger m => MonadLogger (ExceptT e m)
newtype ViaRef r m a = ViaRef (ReaderT r m a) deriving newtype (Functor, Applicative, Monad, MonadIO, MonadReader r)
class HasLog r where logRef :: r -> IORef [String]
instance (HasLog r, MonadIO m) => MonadLogger (ViaRef r m) where
  logMsg s = do { r <- asks logRef; liftIO (modifyIORef r (s :)) }
data Env = Env { envLog :: IORef [String], envDepth :: Int, envRes :: IORef (Int, IM.IntMap (IO ())) }
instance HasLog Env where logRef = envLog
newtype App a = App { unApp :: ReaderT Env IO a }
  deriving newtype (Functor, Applicative, Monad, MonadIO, MonadReader Env, MonadUnliftIO, MonadFail)
  deriving MonadLogger via (ViaRef Env IO)
class MonadUnliftIO m => MonadResource m where allocate :: IO a -> (a -> IO ()) -> m (Int, a)
instance MonadResource App where
  allocate acq rel = do
    ref <- asks envRes
    liftIO . mask_ $ do
      a <- acq
      (n, m) <- readIORef ref
      writeIORef ref (n + 1, IM.insert n (rel a) m)
      pure (n, a)
release :: Int -> App ()
release k = do { ref <- asks envRes; liftIO (join (atomicModifyIORef ref (\(n, m) -> ((n, IM.delete k m), IM.findWithDefault (pure ()) k m)))) }
runApp :: App a -> IO (Either SomeException a, [String])
runApp a = do
  l <- newIORef []; r <- newIORef (0, IM.empty)
  x <- try (runReaderT (unApp a) (Env l 0 r) `finally` (readIORef r >>= mapM_ snd . IM.toDescList . snd))
  (,) x . reverse <$> readIORef l
bracketU :: MonadUnliftIO m => m a -> (a -> m b) -> (a -> m c) -> m c
bracketU a r u = withRunInIO $ \run -> bracket (run a) (run . r) (run . u)
newtype MaxI = MaxI Int deriving (Show, Eq, Ord)
instance Semigroup MaxI where (<>) = max
instance Monoid MaxI where mempty = MaxI minBound
newtype Stats = Stats (Sum Int, MaxI) deriving (Semigroup, Monoid) via (Sum Int, MaxI) deriving stock Show
newtype Counter m a = Counter (StateT Int m a) deriving (Functor, Applicative, Monad, MonadTrans, MonadLogger, MonadError e, MonadReader r)
tick :: Monad m => Counter m Int
tick = Counter (state (\n -> (n, n + 1)))
runCounter :: Counter m a -> m (a, Int)
runCounter (Counter m) = runStateT m 0
step :: (MonadLogger m, MonadError String m) => Int -> m Int
step n | n > 2 = throwError ("too deep: " ++ show n)
       | otherwise = logMsg ("step " ++ show n) >> pure (n * n)
main :: IO ()
main = do
  (r, l) <- runApp $ do
    (k, a) <- allocate (putStrLn "open a" >> pure 'a') (\c -> putStrLn ("close " ++ [c]))
    _ <- allocate (putStrLn "open b" >> pure 'b') (\c -> putStrLn ("close " ++ [c]))
    release k
    x <- runExceptT (runCounter (do { a <- tick; b <- tick; lift (step (a + b)) ; c <- tick; Counter (lift (step (c + 1))) }))
    logMsg (show x)
    y <- bracketU (logMsg "acq" >> asks envDepth) (\_ -> logMsg "rel") (\d -> local (\e -> e { envDepth = d + 1 }) (asks envDepth))
    logMsg (show y)
    _ <- bracketU (pure ()) (\_ -> logMsg "rel2") (\_ -> liftIO (throwIO (userError "boom")))
    logMsg "never"
  print (either show show r); mapM_ putStrLn l
  print (foldMap (\n -> Stats (Sum n, MaxI n)) [3, 9, 2])
  (r2, l2) <- runApp (do { Just x <- pure (Nothing :: Maybe Int); pure x })
  print (either (takeWhile (/= (toEnum 39)) . show) show r2, l2)
  print (runWriter (runExceptT (forM_ [1 .. 5 :: Int] (\i -> do { lift (tell [i]); when (i == 3) (throwError "three") }))))

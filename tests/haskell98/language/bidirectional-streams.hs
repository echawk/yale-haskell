{-# LANGUAGE RankNTypes, KindSignatures #-}
module Main where
-- pipes style: bidirectional proxies, composition both ways, folds over producers
import Control.Monad
import Control.Monad.State.Strict
import Control.Monad.Trans.Class
import Control.Monad.IO.Class
import Control.Monad.Writer.Strict (runWriterT, tell, WriterT)
import Data.Void
import Data.Functor.Identity
import Data.IORef
data Proxy a' a b' b m r = Request a' (a -> Proxy a' a b' b m r) | Respond b (b' -> Proxy a' a b' b m r) | M (m (Proxy a' a b' b m r)) | Pure r
instance Monad m => Functor (Proxy a' a b' b m) where fmap = liftM
instance Monad m => Applicative (Proxy a' a b' b m) where { pure = Pure; (<*>) = ap; a *> b = a >>= \_ -> b }
instance Monad m => Monad (Proxy a' a b' b m) where
  p0 >>= f = go p0 where { go (Request a' fa) = Request a' (go . fa); go (Respond b fb') = Respond b (go . fb'); go (M m) = M (fmap go m); go (Pure r) = f r }
instance MonadTrans (Proxy a' a b' b) where lift m = M (Pure <$> m)
instance MonadIO m => MonadIO (Proxy a' a b' b m) where liftIO = lift . liftIO
type Effect = Proxy Void () () Void
type Producer b = Proxy Void () () b
type Pipe a b = Proxy () a () b
type Consumer a = Proxy () a () Void
type Producer' b m r = forall x' x. Proxy x' x () b m r
runEffect :: Monad m => Effect m r -> m r
runEffect (Request v _) = absurd v
runEffect (Respond v _) = absurd v
runEffect (M m) = m >>= runEffect
runEffect (Pure r) = pure r
yield :: Monad m => a -> Producer' a m ()
yield a = Respond a Pure
await :: Monad m => Proxy () a y' y m a
await = Request () Pure
infixl 4 >->
(>->) :: Monad m => Proxy a' a () b m r -> Proxy () b c' c m r -> Proxy a' a c' c m r
p >-> q = (\() -> p) +>> q
(+>>) :: Monad m => (b' -> Proxy a' a b' b m r) -> Proxy b' b c' c m r -> Proxy a' a c' c m r
fb' +>> p = case p of { Request b' fb -> fb' b' >>~ fb; Respond c fc' -> Respond c (\c' -> fb' +>> fc' c'); M m -> M (fmap (fb' +>>) m); Pure r -> Pure r }
(>>~) :: Monad m => Proxy a' a b' b m r -> (b -> Proxy b' b c' c m r) -> Proxy a' a c' c m r
p >>~ fb = case p of { Request a' fa -> Request a' (\a -> fa a >>~ fb); Respond b fb' -> fb' +>> fb b; M m -> M (fmap (>>~ fb) m); Pure r -> Pure r }
for :: Monad m => Proxy x' x b' b m a' -> (b -> Proxy x' x c' c m b') -> Proxy x' x c' c m a'
for p0 fb = go p0 where { go (Request x' fx) = Request x' (go . fx); go (Respond b fb') = fb b >>= go . fb'; go (M m) = M (fmap go m); go (Pure a) = Pure a }
each :: (Monad m, Foldable f) => f a -> Producer' a m ()
each xs = foldr (\a p -> yield a >>= \_ -> p) (pure ()) xs
mapP :: Monad m => (a -> b) -> Pipe a b m r
mapP f = forever (await >>= \a -> yield (f a))
takeP :: Monad m => Int -> Pipe a a m ()
takeP n = replicateM_ n (await >>= \a -> yield a)
filterP :: Monad m => (a -> Bool) -> Pipe a a m r
filterP p = forever (do { x <- await; when (p x) (yield x) })
scan :: Monad m => (x -> a -> x) -> x -> (x -> b) -> Pipe a b m r
scan step b done = yield (done b) >> forever' b where forever' x = do { a <- await; let { x' = step x a }; yield (done x'); forever' x' }
foldP :: Monad m => (x -> a -> x) -> x -> (x -> b) -> Producer a m () -> m b
foldP step b done = go b where { go _ (Request v _) = absurd v; go x (Respond a fu) = let x' = step x a in x' `seq` go x' (fu ()); go x (M m) = m >>= go x; go x (Pure _) = pure (done x) }
next :: Monad m => Producer a m r -> m (Either r (a, Producer a m r))
next (Request v _) = absurd v
next (Respond a fu) = pure (Right (a, fu ()))
next (M m) = m >>= next
next (Pure r) = pure (Left r)
zipP :: Monad m => Producer a m r -> Producer b m r -> Producer (a, b) m r
zipP p q = do { x <- lift (next p); case x of { Left r -> pure r; Right (a, p') -> do { y <- lift (next q); case y of { Left r -> pure r; Right (b, q') -> yield (a, b) >> zipP p' q' } } } }
main :: IO ()
main = do
  l <- newIORef []
  let say = modifyIORef l . (:)
      src = forM_ [1 :: Int ..] (\i -> lift (say ("make " ++ show i)) >> yield i)
  runEffect (src >-> filterP even >-> mapP (* 10) >-> takeP 2 >-> forever (await >>= lift . say . ("got " ++) . show))
  readIORef l >>= mapM_ putStrLn . reverse
  print (runIdentity (foldP (+) 0 id (each [1 .. 100000 :: Int] >-> mapP (* 2))))
  print =<< foldP (flip (:)) [] reverse (each "abc" >-> scan (flip (:)) "" id)
  print (runIdentity (foldP (flip (:)) [] reverse (zipP (each [1 :: Int ..]) (each "xyz"))))
  (r, s) <- runStateT (runEffect (for (each [3, 1, 2 :: Int]) (\x -> do { n <- lift get; lift (put (n * 10 + x)); lift (lift (print n)) }))) 0
  print (r, s)
  ((), w) <- runWriterT (runEffect (each ["a", "b"] >-> (replicateM_ 2 (await >>= lift . tell))))
  putStrLn w
  let server n = do { q <- Respond (n :: Int) Pure; server (n + length (q :: String)) }
      client k = if k == (0 :: Int) then pure "done" else do { a <- Request (replicate k 'x') Pure; lift (print a); client (k - 1) }
  putStrLn =<< runEffect ((\q -> server (length q)) +>> client 3)

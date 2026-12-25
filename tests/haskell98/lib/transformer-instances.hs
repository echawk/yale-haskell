-- transformers' and mtl's instances: Eq, Ord, Read and Show of the
-- transformers, and the classes lifted through each other
import Control.Applicative.Backwards
import Control.Applicative.Lift
import Control.Monad.Cont
import Control.Monad.Except
import Control.Monad.Identity
import Control.Monad.Reader
import Control.Monad.RWS
import Control.Monad.State
import Control.Monad.Trans.Cont (evalCont, evalContT)
import Control.Monad.Writer
import Control.Monad.Trans.Identity
import Control.Monad.Trans.Maybe
import qualified Control.Monad.Writer.Strict as S
import Control.Monad.Zip
import Data.Bifunctor
import Data.Functor.Constant
import Data.Functor.Reverse

rt :: (Eq a, Ord a, Show a, Read a) => a -> a -> IO ()
rt x y = print x >> print (read (show x) == x, compare x y, x == y, max x y == y)

counter :: (MonadState Int m, MonadReader Int m, MonadWriter [String] m) => m Int
counter = do
  n <- asks (* 2)
  modify (+ n)
  s <- get
  tell [show s]
  local (+ 1) (asks (+ s))

main :: IO ()
main = do
  rt (ExceptT [Left 'a', Right 1]) (ExceptT [Right 2])
  rt (MaybeT (Just (Just 3))) (MaybeT (Just Nothing))
  rt (IdentityT [1, 2]) (IdentityT [1, 3])
  rt (WriterT [(1, "x")]) (WriterT [(1, "y")])
  rt (S.WriterT (Just ('c', [True]))) (S.WriterT Nothing)
  rt (Backwards (Just 1)) (Backwards Nothing)
  rt (Reverse [1, 2]) (Reverse [2])
  rt [Pure 1, Other (Just 2)] [Other Nothing]
  rt (Constant 1 :: Constant Int Char) (Constant 2)
  print (bimap (+ 1) not (Constant 3))
  print (runIdentity (runRWST (runIdentityT counter) 5 100))
  print (runIdentity (runRWST (runExceptT (counter >>= \n -> throwError n `catchError` (pure . negate))) 5 100 :: Identity (Either Int Int, Int, [String])))
  print (evalCont (execStateT (runReaderT (callCC (\k -> lift (put 5) >> k () >> lift (put 6))) 'r') 0))
  print (runWriter (evalContT (callCC (\k -> lift (tell "a") >> k 1 >> lift (tell "b") >> pure 2))))
  print (runState (evalContT (modify (+ 1) >> gets (* 2))) 20, runReader (evalContT (local (++ "!") ask)) "hi")
  print (evalCont (runWriterT (callCC (\k -> tell "x" >> k 'c' >> tell "y" >> pure 'd'))))
  print (runExceptT (mzip (ExceptT [Right 1, Left 'e']) (ExceptT [Right 'x', Right 'y'])))
  print (runMaybeT (mzipWith (+) (MaybeT [Just 1, Nothing]) (MaybeT [Just 10, Just 20])), runWriter (mzip (tell "a") (tell "b")))
  print (listen ("log", 1) :: (String, (Int, String)))

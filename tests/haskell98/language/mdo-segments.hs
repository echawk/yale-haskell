{-# LANGUAGE RecursiveDo #-}
-- mdo's recursive groups are the smallest ones: what follows a group sees
-- its values whole, and a let that only it uses stays polymorphic.
import Control.Monad.Fix
import Data.IORef
data Node = Node Int (IORef Node)
main = do
  t <- mdo xs <- return (1:xs)
           print (length (take 10 xs))
           return (take 10 xs)
  print t
  Node a r <- mdo
    r1 <- newIORef (Node 0 r2)
    putStrLn "between"
    r2 <- newIORef (Node 1 r1)
    let f 0 = 1
        f n = n * g (n - 1)
        g = f
        i x = x
    print (f 5, i 'c', i True)
    readIORef r1
  Node b _ <- readIORef r
  print (a, b)

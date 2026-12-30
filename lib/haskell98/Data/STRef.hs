-- Data.STRef (base): mutable references in the ST monad, as IORefs.
module Data.STRef (
    STRef, newSTRef, readSTRef, writeSTRef, modifySTRef, modifySTRef'
  ) where

import STBase (ST, unsafeIOToST)
import Data.IORef

newtype STRef s a = STRef (IORef a)
type role STRef nominal representational

instance Eq (STRef s a) where
  STRef a == STRef b = a == b

newSTRef :: a -> ST s (STRef s a)
newSTRef x = unsafeIOToST (newIORef x >>= \r -> return (STRef r))

readSTRef :: STRef s a -> ST s a
readSTRef (STRef r) = unsafeIOToST (readIORef r)

writeSTRef :: STRef s a -> a -> ST s ()
writeSTRef (STRef r) x = unsafeIOToST (writeIORef r x)

modifySTRef :: STRef s a -> (a -> a) -> ST s ()
modifySTRef (STRef r) f = unsafeIOToST (modifyIORef r f)

modifySTRef' :: STRef s a -> (a -> a) -> ST s ()
modifySTRef' (STRef r) f = unsafeIOToST (modifyIORef' r f)

{-# newSTRef :: Inline #-}
{-# readSTRef :: Inline #-}
{-# writeSTRef :: Inline #-}
{-# modifySTRef :: Inline #-}
{-# modifySTRef' :: Inline #-}

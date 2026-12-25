-- System.Mem.StableName (base): a name for an object, equal for the same
-- object.  Here it is the object itself, compared by identity, with a
-- number given out when it is first named.  A name keeps its object
-- alive while the name is.  Naming does not evaluate; as in GHC, a value
-- may have another name once it is evaluated.
module System.Mem.StableName (StableName, makeStableName, hashStableName, eqStableName) where

import BasePrims (primStableNameHash)

data StableName a = StableName a Int

makeStableName :: a -> IO (StableName a)
makeStableName x = primStableNameHash x >>= \n -> return (StableName x n)

hashStableName :: StableName a -> Int
hashStableName (StableName _ n) = n

instance Eq (StableName a) where
  StableName _ m == StableName _ n = m == n

eqStableName :: StableName a -> StableName b -> Bool
eqStableName (StableName _ m) (StableName _ n) = m == n

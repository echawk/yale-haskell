-- Data.Proxy (base)
module Data.Proxy (Proxy(Proxy), asProxyTypeOf, KProxy(KProxy)) where

import Prelude hiding (foldr)
import PreludeModern
import Monad (MonadPlus)

data Proxy t = Proxy deriving (Eq, Ord, Show, Read, Bounded)

-- base's instances
instance Functor Proxy where
  fmap _ _ = Proxy
instance Applicative Proxy where
  pure _ = Proxy
  _ <*> _ = Proxy
instance Alternative Proxy where
  empty = Proxy
  _ <|> _ = Proxy
instance Monad Proxy where
  return _ = Proxy
  _ >>= _ = Proxy
instance Foldable Proxy where
  foldMap _ _ = mempty
  foldr _ z _ = z
instance Traversable Proxy where
  traverse _ _ = pure Proxy
instance Semigroup (Proxy s) where
  _ <> _ = Proxy
instance Monoid (Proxy s) where
  mempty = Proxy

instance Enum (Proxy t) where
  fromEnum _ = 0
  toEnum 0 = Proxy
  toEnum _ = error "Proxy.toEnum: 0 expected"

asProxyTypeOf :: a -> proxy a -> a
asProxyTypeOf x _ = x

-- a proxy for a kind
data KProxy t = KProxy

instance MonadPlus Proxy
instance Ix (Proxy s) where
  range _ = [Proxy]
  index _ _ = 0
  inRange _ _ = True
  rangeSize _ = 1

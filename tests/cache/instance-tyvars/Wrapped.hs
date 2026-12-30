module Wrapped where
import Arr
import Control.Applicative

-- a type variable of one of the Functor instances had the name of one of
-- fmap's, whose class comes from the cache, and its Applicative instance was
-- refused.  (The names are numbered: hence so many of them, and V.)
newtype W1 a b c = W1 { unW1 :: a b c }
instance Arr a => Functor (W1 a b) where fmap f (W1 u) = W1 (u >+> ar f)
instance Arr a => Applicative (W1 a b) where
  pure x = W1 (ar (const x))
  liftA2 f (W1 u) (W1 v) = W1 (both u v >+> ar (uncurry f))

newtype W2 a b c = W2 { unW2 :: a b c }
instance Arr a => Functor (W2 a b) where fmap f (W2 u) = W2 (u >+> ar f)
instance Arr a => Applicative (W2 a b) where
  pure x = W2 (ar (const x))
  liftA2 f (W2 u) (W2 v) = W2 (both u v >+> ar (uncurry f))

newtype W3 a b c = W3 { unW3 :: a b c }
instance Arr a => Functor (W3 a b) where fmap f (W3 u) = W3 (u >+> ar f)
instance Arr a => Applicative (W3 a b) where
  pure x = W3 (ar (const x))
  liftA2 f (W3 u) (W3 v) = W3 (both u v >+> ar (uncurry f))

newtype W4 a b c = W4 { unW4 :: a b c }
instance Arr a => Functor (W4 a b) where fmap f (W4 u) = W4 (u >+> ar f)
instance Arr a => Applicative (W4 a b) where
  pure x = W4 (ar (const x))
  liftA2 f (W4 u) (W4 v) = W4 (both u v >+> ar (uncurry f))

newtype W5 a b c = W5 { unW5 :: a b c }
instance Arr a => Functor (W5 a b) where fmap f (W5 u) = W5 (u >+> ar f)
instance Arr a => Applicative (W5 a b) where
  pure x = W5 (ar (const x))
  liftA2 f (W5 u) (W5 v) = W5 (both u v >+> ar (uncurry f))

newtype W6 a b c = W6 { unW6 :: a b c }
instance Arr a => Functor (W6 a b) where fmap f (W6 u) = W6 (u >+> ar f)
instance Arr a => Applicative (W6 a b) where
  pure x = W6 (ar (const x))
  liftA2 f (W6 u) (W6 v) = W6 (both u v >+> ar (uncurry f))

newtype W7 a b c = W7 { unW7 :: a b c }
instance Arr a => Functor (W7 a b) where fmap f (W7 u) = W7 (u >+> ar f)
instance Arr a => Applicative (W7 a b) where
  pure x = W7 (ar (const x))
  liftA2 f (W7 u) (W7 v) = W7 (both u v >+> ar (uncurry f))

newtype W8 a b c = W8 { unW8 :: a b c }
instance Arr a => Functor (W8 a b) where fmap f (W8 u) = W8 (u >+> ar f)
instance Arr a => Applicative (W8 a b) where
  pure x = W8 (ar (const x))
  liftA2 f (W8 u) (W8 v) = W8 (both u v >+> ar (uncurry f))

newtype V a b c = V (a b c)
instance Arr a => Functor (V a b) where fmap f (V u) = V (u >+> ar f)

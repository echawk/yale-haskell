{-# LANGUAGE FlexibleInstances, FlexibleContexts, MultiParamTypeClasses, UndecidableInstances #-}
module CloserInstanceClasses (C(..), L(..), K(..)) where
class K a where k :: a -> String
instance K Int where k = show
class C f a where c :: f a -> String
newtype L a = L [a]
data N
instance C L N where c _ = "none"
instance {-# OVERLAPPABLE #-} K a => C L a where c (L xs) = concatMap k xs

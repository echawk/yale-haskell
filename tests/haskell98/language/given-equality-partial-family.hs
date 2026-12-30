{-# LANGUAGE TypeFamilies, UndecidableInstances, UndecidableSuperClasses, FlexibleContexts #-}
-- C m ~ (,), given, decides C m a b
import Data.Kind
class Mo m where
  type C m :: Type -> Type -> Type
  jn :: C m m m -> m
instance Mo Int where
  type C Int = (,)
  jn (x, y) = x + y
class Sg m where
  sg :: m -> m -> m
class Sg2 m where
  sg2 :: m -> m -> m
newtype W m = W m deriving Show
instance (C m ~ (,), Mo m) => Sg (W m) where
  sg (W a) (W b) = W (curry jn a b)
instance (C m ~ (,), Mo m) => Sg2 m where
  sg2 = curry jn
f :: (C m ~ (,), Mo m) => m -> m -> m
f = curry jn
main = print (f 1 (2::Int)) >> print (sg (W 1) (W (4 :: Int))) >> print (sg2 1 (5 :: Int))

{-# LANGUAGE FlexibleContexts, FlexibleInstances, MultiParamTypeClasses, NoMonomorphismRestriction, UndecidableInstances, TypeFamilies, DataKinds #-}
import GHC.TypeLits
class X a b where
  convert :: a -> b
instance X Int String where
  convert = show
instance X String String where
  convert = id
instance {-# OVERLAPPABLE #-} TypeError (Text "Oops") => X a b where
  convert = error "unreachable"
type family F a where
  F String = String
  F Int    = String
convert_f :: X a (F a) => a -> a -> F a
convert_f _ = convert
class Poly a where
  poly :: a
instance Poly String where
  poly = "hi"
instance Poly Int where
  poly = 2
oops = convert_f poly
oops2 x = convert_f poly x
conv x = convert x ++ "!"
main = do
  putStrLn (oops (3 :: Int))
  putStrLn (oops2 "b")
  putStrLn (conv (4 :: Int))

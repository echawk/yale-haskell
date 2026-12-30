{-# LANGUAGE FunctionalDependencies, UndecidableInstances #-}
-- a polymorphic argument's constraint (TV Integer s) is given to the context of an
-- instance used in it
class TV a t | t -> a where tv :: t -> a
newtype Mod s a = Mod a deriving Show
class Nu a where pl :: a -> a -> a
instance (TV a s, Integral a) => Nu (Mod s a) where pl (Mod x) (Mod y) = Mod ((x + y) `mod` tv (undefined :: s))
data Z
instance TV Integer Z where tv = const 7
main = print (inM' (\x -> pl x x) 6)
inM' :: (forall s. TV Integer s => Mod s Integer -> Mod s Integer) -> Integer -> Integer
inM' f x = case f (Mod x :: Mod Z Integer) of Mod y -> y

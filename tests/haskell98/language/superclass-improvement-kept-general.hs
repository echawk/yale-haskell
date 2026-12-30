-- and leaves a function's own type variables general
{-# LANGUAGE TypeFamilies, MultiParamTypeClasses, FunctionalDependencies #-}
module Main where
class a ~ Int => D a where { d :: a -> String }
instance D Int where d = show
un :: D a => a -> String
un x = let g () = d x in g ()
un2 :: (D a, D b) => a -> b -> String
un2 x y = d x ++ h y where h z = d z
class C1 a b | b -> a where { c1 :: b -> a }
class C1 a b => C2 a b where { c2 :: b -> b }
instance C1 Int Bool where c1 = fromEnum
instance C2 Int Bool where c2 = not
k :: C2 a b => b -> a
k x = c1 (c2 x)
main = do { putStrLn (un 4); putStrLn (un2 (read "3") 5); print (k True) }

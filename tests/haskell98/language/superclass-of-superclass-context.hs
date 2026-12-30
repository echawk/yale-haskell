{-# LANGUAGE UndecidableInstances, OverlappingInstances, FunctionalDependencies #-}
module Main where
class Show a => D c a where nm :: c -> a -> String
class D Int a => Xm a where { rd :: Int -> [a]; rd _ = [] }
class S x a where dict :: x -> a
data XD a = XD (Int -> [a])
instance Xm t => S Int (XD t) where dict _ = XD rd
instance Xm t => S Bool (XD t) where dict b = XD (\n -> if b then rd n else rd (n + 1))
data Y = Y | N deriving Show
instance D c Y where nm _ _ = "Y"
instance Xm Y where rd n = replicate n Y
instance D c a => D c [a] where nm p x = "[" ++ nm p (head x) ++ "]"
instance Xm a => Xm [a] where rd n = [rd n]
newtype W a = W a deriving Show
instance Xm a => D c (W a) where nm p (W x) = show x ++ nm (3 :: Int) x
instance Xm a => Xm (W a) where rd n = map W (rd n)
g :: forall t. Xm t => t -> Int
g x = case (dict (1 :: Int), dict False) of (XD f, XD h) -> length (f 3 `asTypeOf` [x]) + length (h 3 `asTypeOf` [x])
main = do { print (g Y); print (g [Y]); print (g (W [Y])); putStrLn (nm 'c' (W [Y])) }

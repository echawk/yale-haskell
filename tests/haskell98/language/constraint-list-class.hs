{-# LANGUAGE TypeFamilies, DataKinds, GADTs, UndecidableInstances, ConstraintKinds, UndecidableSuperClasses #-}
module Main where
import Data.Kind
import Data.Functor.Identity
import Data.Proxy
data NP f xs where { Nil :: NP f '[]; (:*) :: f x -> NP f xs -> NP f (x ': xs) }
infixr 5 :*
data NS f xs where { Z :: f x -> NS f (x ': xs); S :: NS f xs -> NS f (x ': xs) }
type family All (c :: k -> Constraint) (xs :: [k]) :: Constraint where { All c '[] = (); All c (x ': xs) = (c x, All c xs) }
class (All Show xs) => AllShow xs
instance All Show xs => AllShow xs
class Named xs where { name :: Proxy xs -> String; name _ = "named" }
instance Named xs
fields, fields2 :: AllShow xs => NP Identity xs -> [String]
fields Nil = []
fields (Identity x :* r) = show x : fields r
fields2 = f2
f2 :: All Show xs => NP Identity xs -> [String]
f2 Nil = []
f2 (Identity x :* r) = show x : f2 r
names :: NS (NP Identity) xss -> String
names (Z (np :: NP Identity xs)) = name (Proxy :: Proxy xs)
names (S r) = names r
go :: All AllShow xss => NS (NP Identity) xss -> [String]
go (Z np) = fields np ++ fields2 np
go (S r) = go r
main = do
  putStrLn (names (Z Nil))
  print (go (S (Z (Identity 'a' :* Identity True :* Nil)) :: NS (NP Identity) '[ '[Int], '[Char, Bool]]))

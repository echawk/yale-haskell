{-# LANGUAGE DataKinds, TypeFamilies, UndecidableInstances #-}
import GHC.Generics
import Data.Proxy
p :: Rep [a] x -> Rep [a] x
p = id
data T a = a :* T a | E deriving Generic
infixr 5 :*
type family Fix r where
  Fix (D1 (MetaData _ _ _ _) f) = Fix f
  Fix (C1 (MetaCons _ fix _) _) = '[fix]
  Fix (f :+: g) = Fix f
f1 :: Proxy (Fix (Rep (T a))) -> Proxy '[ 'InfixI 'RightAssociative 5]
f1 = id

f2 :: Proxy (Fix (Rep [a])) -> Proxy '[ 'PrefixI ]
f2 = id
main :: IO ()
main = do
  print (from "ab")
  print (from "")
  print (to (from "ab") :: String)

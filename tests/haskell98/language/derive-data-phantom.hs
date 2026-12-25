{-# LANGUAGE DeriveDataTypeable #-}
import Data.Data
import Data.Kind (Type)
newtype Flags (f :: Type) = Flags Integer deriving (Eq, Show, Data)
data P a b = P1 b | P2 Int deriving (Show, Data)
data TF = TF deriving (Show, Data)
main :: IO ()
main = do
  print (toConstr (Flags 3 :: Flags TF))
  print (typeOf (Flags 3 :: Flags TF))
  print (gmapQ (const ()) (P2 3 :: P TF Char))
  print (dataTypeOf (P1 'c' :: P Int Char))

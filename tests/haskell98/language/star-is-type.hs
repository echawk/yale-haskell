{-# LANGUAGE DataKinds #-}
import Data.Proxy
import Data.Typeable
import Data.Kind (Type)
type P = Proxy *
f :: forall (a :: *) . Typeable a => a -> String
f = show . typeOf
data T (f :: * -> *) = T (f Int)
-- * is a type (StarIsType), and Typeable shows Type so.
main :: IO ()
main = do
  print (typeRep (Proxy :: Proxy (Maybe [(Bool, Char)])))
  print (f (Just 'x'))
  print (typeRep (Proxy :: Proxy Type))
  putStrLn (f 'x')
  case T (Just 1) of T m -> print m

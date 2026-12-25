{-# LANGUAGE ScopedTypeVariables, KindSignatures, PolyKinds #-}
import Data.Typeable
import Data.Dynamic
import Data.Functor.Compose

names :: forall f a. (Typeable f, Typeable a) => Proxy (f a) -> (String, String, String)
names p = (show (typeRep p), show (typeRep (Proxy :: Proxy f)), show (typeRep (Proxy :: Proxy a)))

three :: forall t a b. (Typeable t, Typeable a, Typeable b) => t a b -> (TypeRep, [TypeRep], TypeRep)
three x = let r = typeOf x in (r, typeRepArgs r, typeRep (Proxy :: Proxy (t a)))

wrap :: (Typeable m, Typeable a) => m a -> Dynamic
wrap = toDyn

back :: (Typeable m, Typeable a) => Dynamic -> Maybe (m a)
back = fromDynamic

main :: IO ()
main = do
  print (names (Proxy :: Proxy (Maybe Int)))
  print (names (Proxy :: Proxy (Either String Bool)))
  print (names (Proxy :: Proxy (Either (Maybe Int) Char)))
  print (three (Left 'x' :: Either Char Int))
  print (three (1 :: Int, "s"))
  print (wrap (Just 'c'))
  print (back (wrap (Just 'c')) :: Maybe (Maybe Char))
  print (back (wrap (Just 'c')) :: Maybe [Char])
  print (typeOf (Just [1 :: Int]) == typeRep (Proxy :: Proxy (Maybe [Int])))
  print (gcast (Just 'x') :: Maybe (Maybe Char))

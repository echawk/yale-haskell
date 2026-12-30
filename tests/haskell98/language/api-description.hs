-- routes described by a type, as servant's
{-# LANGUAGE DataKinds, TypeOperators, TypeFamilies, UndecidableInstances, AllowAmbiguousTypes, OverloadedStrings #-}
module Main where
import Data.Kind
import Data.Proxy
import GHC.TypeLits
import Data.List (intercalate)
import Text.Read (readMaybe)
-- a servant in small
data (path :: k) :> (rest :: Type)
infixr 4 :>
data a :<|> b = a :<|> b
infixr 3 :<|>
data Capture (name :: Symbol) (a :: Type)
data QueryParam (name :: Symbol) (a :: Type)
data Get (a :: Type)
class HasServer api where
  type Server api :: Type
  route :: Proxy api -> Server api -> ([String], [(String, String)]) -> Maybe String
instance Show a => HasServer (Get a) where
  type Server (Get a) = a
  route _ x ([], _) = Just (show x)
  route _ _ _ = Nothing
instance (KnownSymbol s, HasServer r) => HasServer (s :> r) where
  type Server (s :> r) = Server r
  route _ h (p:ps, q) | p == symbolVal (Proxy :: Proxy s) = route (Proxy :: Proxy r) h (ps, q)
  route _ _ _ = Nothing
instance (Read a, HasServer r) => HasServer (Capture n a :> r) where
  type Server (Capture n a :> r) = a -> Server r
  route _ h (p:ps, q) = readMaybe p >>= \x -> route (Proxy @r) (h x) (ps, q)
  route _ _ _ = Nothing
instance (KnownSymbol n, Read a, HasServer r) => HasServer (QueryParam n a :> r) where
  type Server (QueryParam n a :> r) = Maybe a -> Server r
  route _ h (ps, q) = route (Proxy @r) (h (lookup (symbolVal (Proxy @n)) q >>= readMaybe)) (ps, q)
instance (HasServer a, HasServer b) => HasServer (a :<|> b) where
  type Server (a :<|> b) = Server a :<|> Server b
  route _ (a :<|> b) r = case route (Proxy @a) a r of { Just x -> Just x; Nothing -> route (Proxy @b) b r }
type Api = "add" :> Capture "x" Int :> Capture "y" Int :> Get Int
      :<|> "hello" :> QueryParam "n" Int :> Get [String]
      :<|> "version" :> Get (Int, Int)
server :: Server Api
server = (+) :<|> (\n -> replicate (maybe 1 id n) "hi") :<|> (1, 2)
class HasDoc api where doc :: [String]
instance HasDoc (Get a) where doc = [""]
instance (KnownSymbol s, HasDoc r) => HasDoc (s :> r) where doc = map (("/" ++ symbolVal (Proxy @s)) ++) (doc @r)
instance (KnownSymbol s, HasDoc r) => HasDoc (Capture s a :> r) where doc = map (("/:" ++ symbolVal (Proxy @s)) ++) (doc @r)
instance (KnownSymbol s, HasDoc r) => HasDoc (QueryParam s a :> r) where doc = map (++ ("?" ++ symbolVal (Proxy @s))) (doc @r)
instance (HasDoc a, HasDoc b) => HasDoc (a :<|> b) where doc = doc @a ++ doc @b
main = do
  let go = print . route (Proxy @Api) server
  go (["add","3","4"], []); go (["hello"], [("n","2")]); go (["hello"], []); go (["version"], []); go (["add","x","4"], [])
  putStrLn (intercalate ";" (doc @Api))

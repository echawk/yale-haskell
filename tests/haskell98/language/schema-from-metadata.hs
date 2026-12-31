{-# LANGUAGE TypeFamilies, DeriveGeneric, FlexibleContexts, UndecidableInstances, TypeOperators, DataKinds, AllowAmbiguousTypes, DefaultSignatures, StandaloneDeriving, DeriveAnyClass, DerivingStrategies #-}
module Main where
-- higher-kinded data, generic validation, defaults, and a schema from metadata
import GHC.Generics
import GHC.TypeLits
import Data.Functor.Identity
import Data.Functor.Const
import Data.Kind
import Data.Proxy
import Data.Char (toLower)
import qualified Data.Map as M
type family HKD (f :: Type -> Type) a where { HKD Identity a = a; HKD f a = f a }
data Config f = Config { host :: HKD f String, port :: HKD f Int, tags :: HKD f [String], debug :: HKD f Bool } deriving Generic
deriving instance (Show (HKD f String), Show (HKD f Int), Show (HKD f [String]), Show (HKD f Bool)) => Show (Config f)
class GValidate i o where gvalidate :: i p -> Maybe (o p)
instance GValidate (K1 a (Maybe k)) (K1 a k) where gvalidate (K1 x) = K1 <$> x
instance (GValidate a c, GValidate b d) => GValidate (a :*: b) (c :*: d) where gvalidate (a :*: b) = (:*:) <$> gvalidate a <*> gvalidate b
instance GValidate i o => GValidate (M1 x m i) (M1 x n o) where gvalidate (M1 x) = M1 <$> gvalidate x
validate :: (Generic (f Maybe), Generic (f Identity), GValidate (Rep (f Maybe)) (Rep (f Identity))) => f Maybe -> Maybe (f Identity)
validate = fmap to . gvalidate . from
class GMerge f where gmerge :: f p -> f p -> f p
instance GMerge (K1 i (Maybe a)) where { gmerge (K1 a) (K1 b) = K1 (maybe b Just a) }
instance (GMerge f, GMerge g) => GMerge (f :*: g) where gmerge (a :*: b) (c :*: d) = gmerge a c :*: gmerge b d
instance GMerge f => GMerge (M1 i m f) where gmerge (M1 a) (M1 b) = M1 (gmerge a b)
instance Semigroup (Config Maybe) where a <> b = to (gmerge (from a) (from b))
instance Monoid (Config Maybe) where mempty = Config Nothing Nothing Nothing Nothing
class FromText a where fromText :: String -> Maybe a
instance FromText Int where fromText s = case reads s of { [(n, "")] -> Just n; _ -> Nothing }
instance FromText Bool where fromText s = lookup (map toLower s) [("yes", True), ("no", False)]
instance {-# OVERLAPPING #-} FromText String where fromText = Just
instance FromText a => FromText [a] where fromText = traverse fromText . words
class GFromEnv f where gfromEnv :: String -> M.Map String String -> f p
instance (KnownSymbol n, FromText a) => GFromEnv (M1 S ('MetaSel ('Just n) u s l) (K1 i (Maybe a))) where
  gfromEnv p m = M1 (K1 (M.lookup (p ++ symbolVal (Proxy @n)) m >>= fromText))
instance (GFromEnv f, GFromEnv g) => GFromEnv (f :*: g) where gfromEnv p m = gfromEnv p m :*: gfromEnv p m
instance GFromEnv f => GFromEnv (C1 c f) where gfromEnv p = M1 . gfromEnv p
instance (GFromEnv f, KnownSymbol n) => GFromEnv (D1 ('MetaData n md pk nt) f) where gfromEnv _ = M1 . gfromEnv (map toLower (symbolVal (Proxy @n)) ++ ".")
fromEnv :: (Generic (f Maybe), GFromEnv (Rep (f Maybe))) => M.Map String String -> f Maybe
fromEnv = to . gfromEnv ""
-- schema
data Schema = SPrim String | SList Schema | SRec String [(String, Schema)] | SSum String [Schema] deriving Show
class HasSchema a where
  schema :: Schema
  default schema :: GSchema (Rep a) => Schema
  schema = case gschema @(Rep a) of { [s] -> s; ss -> SSum "?" ss }
instance HasSchema Int where schema = SPrim "int"
instance HasSchema Bool where schema = SPrim "bool"
instance {-# OVERLAPPING #-} HasSchema String where schema = SPrim "string"
instance HasSchema a => HasSchema [a] where schema = SList (schema @a)
class GSchema (f :: Type -> Type) where gschema :: [Schema]
class GFields (f :: Type -> Type) where gfields :: [(String, Schema)]
instance (GSchema f, Datatype d) => GSchema (D1 d f) where gschema = case gschema @f of { [s] -> [s]; ss -> [SSum (datatypeName (undefined :: D1 d f ())) ss] }
instance (GFields f, Constructor c) => GSchema (C1 c f) where gschema = [SRec (conName (undefined :: C1 c f ())) (gfields @f)]
instance (GSchema f, GSchema g) => GSchema (f :+: g) where gschema = gschema @f ++ gschema @g
instance GFields U1 where gfields = []
instance (GFields f, GFields g) => GFields (f :*: g) where gfields = gfields @f ++ gfields @g
instance (Selector s, HasSchema a) => GFields (S1 s (K1 i a)) where gfields = [(selName (undefined :: S1 s (K1 i a) ()), schema @a)]
data Point = Point { px, py :: Int } deriving stock (Show, Generic) deriving anyclass HasSchema
data Shape = Circle { centre :: Point, radius :: Int } | Poly [Point] | Unit deriving stock Generic deriving anyclass HasSchema
type family CountFields (f :: Type -> Type) :: Nat where { CountFields (M1 S m f) = 1; CountFields (M1 i m f) = CountFields f; CountFields (f :*: g) = CountFields f + CountFields g; CountFields U1 = 0 }
main :: IO ()
main = do
  let env = M.fromList [("config.host", "localhost"), ("config.port", "80a"), ("config.tags", "a bc"), ("config.debug", "Yes")]
      c = fromEnv env :: Config Maybe
      d = Config Nothing (Just 8080) (Just []) Nothing
  print c
  print (validate c, validate (c <> d))
  print (fmap port (validate (c <> d)))
  print (schema @Shape); print (schema @[Point])
  print (natVal (Proxy @(CountFields (Rep (Config Identity)))), natVal (Proxy @(CountFields (Rep Point))))
  print (from (Point 1 2))

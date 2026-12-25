{-# LANGUAGE TypeOperators, ExistentialQuantification, ScopedTypeVariables, GADTs, RankNTypes, PolyKinds, PatternSynonyms, ViewPatterns #-}
-- Type.Reflection (base): type-indexed TypeReps, over Data.Typeable's.
module Type.Reflection (
    Typeable, TypeRep, typeRep, typeOf, SomeTypeRep(SomeTypeRep),
    someTypeRep, someTypeRepTyCon, typeRepTyCon, eqTypeRep, decTypeRep,
    withTypeable, splitApps, rnfTypeRep, rnfSomeTypeRep,
    pattern App, pattern Fun, pattern Con, pattern Con', pattern TypeRep,
    (:~:)(Refl), (:~~:)(HRefl),
    TyCon, tyConName, tyConModule, tyConPackage
  ) where

import Data.Typeable (Typeable, TyCon, tyConName, tyConModule, tyConPackage, Proxy(Proxy))
import qualified Data.Typeable as T
import Data.Type.Equality ((:~:)(Refl), (:~~:)(HRefl))
import Data.Void (Void)
import Unsafe.Coerce (unsafeCoerce)
import Data.Type.Equality (TestEquality(testEquality))

newtype TypeRep a = MkTypeRep T.TypeRep

instance Eq (TypeRep a) where
  MkTypeRep a == MkTypeRep b = a == b
instance Ord (TypeRep a) where
  compare (MkTypeRep a) (MkTypeRep b) = compare a b
instance Show (TypeRep a) where
  showsPrec p (MkTypeRep r) = showsPrec p r

typeRep :: Typeable a => TypeRep a
typeRep = r
  where r = MkTypeRep (T.typeRep (proxyOf r))
        proxyOf :: TypeRep a -> Proxy a
        proxyOf _ = Proxy

typeOf :: Typeable a => a -> TypeRep a
typeOf _ = typeRep

data SomeTypeRep = forall a . SomeTypeRep !(TypeRep a)

instance Eq SomeTypeRep where
  SomeTypeRep (MkTypeRep a) == SomeTypeRep (MkTypeRep b) = a == b
instance Show SomeTypeRep where
  showsPrec p (SomeTypeRep r) = showsPrec p r

someTypeRep :: Typeable a => proxy a -> SomeTypeRep
someTypeRep p = SomeTypeRep (MkTypeRep (T.typeRep p))

typeRepTyCon :: TypeRep a -> TyCon
typeRepTyCon (MkTypeRep r) = T.typeRepTyCon r

eqTypeRep :: TypeRep a -> TypeRep b -> Maybe (a :~~: b)
eqTypeRep (MkTypeRep a) (MkTypeRep b)
  | a == b = Just (unsafeCoerce (HRefl :: () :~~: ()))
  | otherwise = Nothing

decTypeRep :: TypeRep a -> TypeRep b -> Either ((a :~~: b) -> Void) (a :~~: b)
decTypeRep a b = case eqTypeRep a b of
  Just e -> Right e
  Nothing -> Left (\_ -> error "decTypeRep: Impossible equality proof")

withTypeable :: forall a r. TypeRep a -> (Typeable a => r) -> r
withTypeable (MkTypeRep t) k = T.withTypeRep (Proxy :: Proxy a) t k

someTypeRepTyCon :: SomeTypeRep -> TyCon
someTypeRepTyCon (SomeTypeRep t) = typeRepTyCon t

splitApps :: TypeRep a -> (TyCon, [SomeTypeRep])
splitApps (MkTypeRep t) = (T.typeRepTyCon t, map some (T.typeRepArgs t))
  where some :: T.TypeRep -> SomeTypeRep
        some a = SomeTypeRep (MkTypeRep a)

rnfTypeRep :: TypeRep a -> ()
rnfTypeRep (MkTypeRep t) = T.rnfTypeRep t

rnfSomeTypeRep :: SomeTypeRep -> ()
rnfSomeTypeRep (SomeTypeRep t) = rnfTypeRep t

-- A representation taken apart, and what that says of its type.
-- (Representations here have no kinds: a Con' has none to give, and
-- a -> b is App of (->) a, not of GHC's FUN 'Many ...)
data AppView t where
  IsApp :: TypeRep a -> TypeRep b -> AppView (a b)
  NotApp :: AppView t

appView :: TypeRep t -> AppView t
appView (MkTypeRep t) = case T.typeRepUnapply t of
  Just (f, x) -> unsafeCoerce (IsApp (MkTypeRep f) (MkTypeRep x))
  Nothing -> NotApp

data FunView t where
  IsFun :: TypeRep a -> TypeRep b -> FunView (a -> b)
  NotFun :: FunView t

funView :: TypeRep t -> FunView t
funView (MkTypeRep t) = case (tyConName (T.typeRepTyCon t), T.typeRepArgs t) of
  ("->", [a, b]) -> unsafeCoerce (IsFun (MkTypeRep a) (MkTypeRep b))
  _ -> NotFun

pattern App :: forall t. () => forall a b. (t ~ a b) => TypeRep a -> TypeRep b -> TypeRep t
pattern App f x <- (appView -> IsApp f x)
  where App (MkTypeRep f) (MkTypeRep x) = MkTypeRep (T.typeRepApply f x)

pattern Fun :: forall f. () => forall a b. (f ~ (a -> b)) => TypeRep a -> TypeRep b -> TypeRep f
pattern Fun a b <- (funView -> IsFun a b)
  where Fun (MkTypeRep a) (MkTypeRep b) = MkTypeRep (T.mkFunTy a b)

conView :: TypeRep a -> Maybe TyCon
conView (MkTypeRep t) = if null (T.typeRepArgs t) then Just (T.typeRepTyCon t) else Nothing

pattern Con :: forall a. TyCon -> TypeRep a
pattern Con c <- (conView -> Just c)

pattern Con' :: forall a. TyCon -> [SomeTypeRep] -> TypeRep a
pattern Con' c ks <- (conView' -> Just (c, ks))

conView' :: TypeRep a -> Maybe (TyCon, [SomeTypeRep])
conView' t = fmap (\c -> (c, [])) (conView t)

{-# COMPLETE Fun, App, Con #-}
{-# COMPLETE Fun, App, Con' #-}

data TypeableInstance a where
  TypeableInstance :: Typeable a => TypeableInstance a

typeableInstance :: forall a. TypeRep a -> TypeableInstance a
typeableInstance r = withTypeable r TypeableInstance

pattern TypeRep :: forall a. () => Typeable a => TypeRep a
pattern TypeRep <- (typeableInstance -> TypeableInstance)
  where TypeRep = typeRep

instance Ord SomeTypeRep where
  compare (SomeTypeRep (MkTypeRep a)) (SomeTypeRep (MkTypeRep b)) = compare a b

instance TestEquality TypeRep where
  testEquality a b = case eqTypeRep a b of
    Just HRefl -> Just Refl
    Nothing -> Nothing

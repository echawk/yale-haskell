{-# LANGUAGE TypeOperators #-}
-- Data.Typeable (base): run-time type representations.  Every type
-- constructor is Typeable without an instance, as in GHC: the type
-- checker makes the dictionary for T t1 .. tn from T's name and the ti's
-- dictionaries (util/instance-manager.mumble's get-typeable-instance;
-- the representation is built by prim.typeable-dict in base-runtime.lisp).
-- deriving Typeable is accepted and does nothing; instances cannot be
-- written.  A type constructor is its name and its defining module.
module Data.Typeable (
    Typeable(primTypeRepOf), TypeRep, TyCon, Proxy(Proxy),
    typeOf, typeRep, cast, eqT, gcast, gcast1, gcast2, eqTypeRep,
    (:~:)(Refl), (:~~:)(HRefl),
    typeRepTyCon, typeRepArgs, splitTyConApp, funResultTy, mkFunTy, tyConName,
    tyConModule, tyConPackage, mkTyCon3, mkTyConApp,
    showsTypeRep, rnfTypeRep, primTypeableDict, typeRepFingerprint,
    typeRepUnapply, typeRepApply, withTypeRep,
    typeOf1, typeOf2, typeOf3, typeOf4, typeOf5, typeOf6, typeOf7,
    trLiftedRep, tyConFingerprint, rnfTyCon
  ) where

import Data.Proxy (Proxy(Proxy))
import Data.Type.Equality ((:~:)(Refl), (:~~:)(HRefl))
import Unsafe.Coerce (unsafeCoerce)
import Data.Bits (xor)
import Data.Char (ord)
import Data.Word (Word64)
import GHC.Fingerprint.Type (Fingerprint(Fingerprint))
import BasePrims (TypeRepObj, primTypeRepCon, primTypeRepApp, primTypeRepName, primTypeRepModule, primTypeRepArity, primTypeRepArg,
                  primTypeableDict)

class Typeable a where
  primTypeRepOf :: Proxy a -> TypeRepObj

-- the application of a type variable (a type constructor's own instance
-- is made when wanted: util/instance-manager.mumble)
instance (Typeable f, Typeable a) => Typeable (f a) where
  primTypeRepOf p = primTypeRepApp (primTypeRepOf (appFun p)) (primTypeRepOf (appArg p))

appFun :: Proxy (f a) -> Proxy f
appFun _ = Proxy
appArg :: Proxy (f a) -> Proxy a
appArg _ = Proxy

data TypeRep = TypeRep TyCon [TypeRep] deriving (Eq, Ord)

-- the name, and the module that defines it
data TyCon = TyCon String String deriving (Eq, Ord)

instance Show TyCon where
  showsPrec _ (TyCon n _) = showString n

tyConName :: TyCon -> String
tyConName (TyCon n _) = n

-- base 4.9's (GHC's Binary TyCon): a type constructor by its package,
-- module and name (Yale Haskell's has no package), and an application
mkTyCon3 :: String -> String -> String -> TyCon
mkTyCon3 _ m n = TyCon n m

mkTyConApp :: TyCon -> [TypeRep] -> TypeRep
mkTyConApp = TypeRep

tyConModule :: TyCon -> String
tyConModule (TyCon _ m) = m

-- Yale Haskell has no packages
tyConPackage :: TyCon -> String
tyConPackage _ = "main"

toObj :: TypeRep -> TypeRepObj
toObj (TypeRep (TyCon n m) as) = foldl primTypeRepApp (primTypeRepCon m n) (map toObj as)

-- For Type.Reflection: a type application's two parts, and back; and
-- Typeable's dictionary for a representation (its one method).
typeRepUnapply :: TypeRep -> Maybe (TypeRep, TypeRep)
typeRepUnapply (TypeRep _ []) = Nothing
typeRepUnapply (TypeRep c as) = Just (TypeRep c (init as), last as)

typeRepApply :: TypeRep -> TypeRep -> TypeRep
typeRepApply (TypeRep c as) a = TypeRep c (as ++ [a])

newtype WithTypeRep a r = WithTypeRep (Typeable a => r)

withTypeRep :: Proxy a -> TypeRep -> (Typeable a => r) -> r
withTypeRep p t k = unsafeCoerce (withProxy p (WithTypeRep k)) (\_ -> toObj t)
  where withProxy :: Proxy a -> WithTypeRep a r -> WithTypeRep a r
        withProxy _ w = w

fromObj :: TypeRepObj -> TypeRep
fromObj o = TypeRep (TyCon (primTypeRepName o) (primTypeRepModule o))
                    [fromObj (primTypeRepArg o i) | i <- [0 .. primTypeRepArity o - 1]]

typeRep :: Typeable a => proxy a -> TypeRep
typeRep p = fromObj (primTypeRepOf (reproxy p))
  where reproxy :: proxy a -> Proxy a
        reproxy _ = Proxy

typeOf :: Typeable a => a -> TypeRep
typeOf x = fromObj (primTypeRepOf (proxyOf x))
  where proxyOf :: a -> Proxy a
        proxyOf _ = Proxy

-- Equal representations have equal fingerprints: two 64-bit FNV-1a
-- hashes (different offsets) of the representation's encoding, each
-- type constructor's module, name and argument count.
typeRepFingerprint :: TypeRep -> Fingerprint
typeRepFingerprint r = Fingerprint (fnv 14695981039346656037 s) (fnv 1099511628211 s)
  where
    s = enc r ""
    enc (TypeRep (TyCon n m) as) =
      showString m . showChar '.' . showString n . showChar '/' .
      shows (length as) . showChar ';' . foldr (.) id (map enc as)
    fnv :: Word64 -> String -> Word64
    fnv = foldl (\h c -> (h `xor` fromIntegral (ord c)) * 1099511628211)

eqTypeRep :: TypeRep -> TypeRep -> Bool
eqTypeRep = (==)

cast :: (Typeable a, Typeable b) => a -> Maybe b
cast x = r
  where r = if typeOf x == typeOf (unJust r) then Just (unsafeCoerce x) else Nothing
        unJust :: Maybe b -> b
        unJust _ = undefined

-- a proof that a and b are the same type, when they are (lens' Data.Data.Lens)
eqT :: (Typeable a, Typeable b) => Maybe (a :~: b)
eqT = r
  where r = if typeRep (left r) == typeRep (right r)
              then Just (unsafeCoerce Refl) else Nothing
        left :: Maybe (x :~: y) -> Proxy x
        left _ = Proxy
        right :: Maybe (x :~: y) -> Proxy y
        right _ = Proxy

gcast :: (Typeable a, Typeable b) => c a -> Maybe (c b)
gcast x = r
  where r = if typeRep (arg x) == typeRep (arg (unJust r))
              then Just (unsafeCoerce x) else Nothing
        arg :: c x -> Proxy x
        arg _ = Proxy
        unJust :: Maybe y -> y
        unJust _ = undefined

-- a cast of a type constructor's application: t to t' under c
gcast1 :: (Typeable t, Typeable t') => c (t a) -> Maybe (c (t' a))
gcast1 x = r
  where r = if typeRep (arg x) == typeRep (arg (unJust r))
              then Just (unsafeCoerce x) else Nothing
        arg :: c (t a) -> Proxy t
        arg _ = Proxy
        unJust :: Maybe y -> y
        unJust _ = undefined

gcast2 :: (Typeable t, Typeable t') => c (t a b) -> Maybe (c (t' a b))
gcast2 x = r
  where r = if typeRep (arg x) == typeRep (arg (unJust r))
              then Just (unsafeCoerce x) else Nothing
        arg :: c (t a b) -> Proxy t
        arg _ = Proxy
        unJust :: Maybe y -> y
        unJust _ = undefined

typeRepTyCon :: TypeRep -> TyCon
typeRepTyCon (TypeRep c _) = c

typeRepArgs :: TypeRep -> [TypeRep]
typeRepArgs (TypeRep _ as) = as

splitTyConApp :: TypeRep -> (TyCon, [TypeRep])
splitTyConApp (TypeRep c as) = (c, as)

mkFunTy :: TypeRep -> TypeRep -> TypeRep
mkFunTy a r = TypeRep (typeRepTyCon (typeOf not)) [a, r]

funResultTy :: TypeRep -> TypeRep -> Maybe TypeRep
funResultTy (TypeRep (TyCon "->" _) [a, r]) b | a == b = Just r
funResultTy _ _ = Nothing

rnfTypeRep :: TypeRep -> ()
rnfTypeRep (TypeRep (TyCon n _) as) = length n `seq` foldr seq () (map rnfTypeRep as)

-- GHC's format: Maybe [Char], Int -> Int, (Int,Bool), Either Int (Maybe Int)
instance Show TypeRep where
  showsPrec = showsTypeRepPrec

showsTypeRep :: TypeRep -> ShowS
showsTypeRep = shows

showsTypeRepPrec :: Int -> TypeRep -> ShowS
showsTypeRepPrec d (TypeRep (TyCon n m) as) = case (n, as) of
  ("Type", []) | m == "PreludeModern" -> showChar '*'
  -- type-level literals (src/compiler/parser/type-parser.mumble)
  ("TypeNat", [a]) -> shows (typeBits a)
  ("TypeSymbol", [a]) -> shows (map typeCharOf (typeElements a))
  ("TypeChar", [_]) -> shows (typeCharOf (TypeRep (TyCon n m) as))
  ("[]", [a]) -> showChar '[' . showsTypeRepPrec 0 a . showChar ']'
  ("->", [a, r]) -> showParen (d > 8) (showsTypeRepPrec 9 a . showString " -> "
                                       . showsTypeRepPrec 8 r)
  ('(' : ',' : _, _) | length as == length n - 1 ->
      showChar '(' . commas (map (showsTypeRepPrec 0) as) . showChar ')'
  (_, []) -> showString n
  _ -> showParen (d > 9) (showString n . foldr (\a s -> showChar ' ' . showsTypeRepPrec 10 a . s) id as)
  where commas [] = id
        commas [s] = s
        commas (s : ss) = s . showChar ',' . commas ss

-- a type-level list's elements, a number's value (its bits, the lowest
-- first) and a character
typeElements :: TypeRep -> [TypeRep]
typeElements (TypeRep _ [x, xs]) = x : typeElements xs
typeElements _ = []

typeBits :: TypeRep -> Integer
typeBits r = foldr (\(TypeRep (TyCon b _) _) n -> 2 * n + (if b == "TypeB1" then 1 else 0)) 0
                   (typeElements r)

typeCharOf :: TypeRep -> Char
typeCharOf (TypeRep _ [a]) = toEnum (fromInteger (typeBits a))
typeCharOf _ = '?'

-- the representation of a type constructor, by a value of it applied
typeOf1 :: Typeable t => t a -> TypeRep
typeOf1 x = typeRep (p x) where { p :: t a -> Proxy t; p _ = Proxy }
typeOf2 :: Typeable t => t a b -> TypeRep
typeOf2 x = typeRep (p x) where { p :: t a b -> Proxy t; p _ = Proxy }
typeOf3 :: Typeable t => t a b c -> TypeRep
typeOf3 x = typeRep (p x) where { p :: t a b c -> Proxy t; p _ = Proxy }
typeOf4 :: Typeable t => t a b c d -> TypeRep
typeOf4 x = typeRep (p x) where { p :: t a b c d -> Proxy t; p _ = Proxy }
typeOf5 :: Typeable t => t a b c d e -> TypeRep
typeOf5 x = typeRep (p x) where { p :: t a b c d e -> Proxy t; p _ = Proxy }
typeOf6 :: Typeable t => t a b c d e f -> TypeRep
typeOf6 x = typeRep (p x) where { p :: t a b c d e f -> Proxy t; p _ = Proxy }
typeOf7 :: Typeable t => t a b c d e f g -> TypeRep
typeOf7 x = typeRep (p x) where { p :: t a b c d e f g -> Proxy t; p _ = Proxy }

-- 'BoxedRep 'Lifted, as GHC prints it
trLiftedRep :: TypeRep
trLiftedRep = TypeRep (TyCon "'BoxedRep" "GHC.Types") [TypeRep (TyCon "'Lifted" "GHC.Types") []]

tyConFingerprint :: TyCon -> Fingerprint
tyConFingerprint c = typeRepFingerprint (TypeRep c [])

rnfTyCon :: TyCon -> ()
rnfTyCon (TyCon n m) = length n `seq` length m `seq` ()

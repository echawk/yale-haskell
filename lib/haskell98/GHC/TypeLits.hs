-- GHC.TypeLits (base): Yale Haskell does not check kinds, so Symbol and
-- Nat are usable as kinds.  Type-level literals ("foo", 3, 'c') are
-- PreludeCore's TypeSymbol, TypeNat and TypeChar over binary digits
-- (parser/type-parser.mumble), with KnownSymbol, KnownNat and KnownChar
-- instances.
{-# LANGUAGE FlexibleInstances, ExistentialQuantification, TypeFamilies, TypeOperators, DataKinds, PolyKinds, RankNTypes, ScopedTypeVariables, NoStarIsType #-}
module GHC.TypeLits (
    Symbol, Nat, Natural, KnownNat(natSing), natVal, natVal', SNat, fromSNat,
    KnownSymbol(symbolSing), symbolVal, symbolVal', SSymbol, fromSSymbol,
    withKnownNat, withSomeSNat, withKnownSymbol, withSomeSSymbol,
    KnownChar(charSing), charVal, charVal', SChar, fromSChar, withKnownChar, withSomeSChar,
    ErrorMessage(..), TypeError, type (+), type (*), type (^), type (-), type (<=?), type (<=), Div, Mod, Log2, CmpNat,
    AppendSymbol, CmpSymbol, CmpChar, ConsSymbol, UnconsSymbol, CharToNat, NatToChar,
    SomeNat(..), someNatVal, sameNat, SomeSymbol(..), someSymbolVal, sameSymbol,
    SomeChar(..), someCharVal, sameChar,
    OrderingI(..), cmpNat, cmpSymbol, cmpChar
  ) where

import Numeric.Natural (Natural)
import Unsafe.Coerce (unsafeCoerce)
import GHC.TypeNats (Nat, KnownNat(natSing), SNat, fromSNat, withKnownNat, withSomeSNat, KnownBits(bitsValue), BitsValue(..), type (+), type (*), type (^), type (-), type (<=?), type (<=), Div, Mod, Log2, CmpNat, SomeNat(..), sameNat, cmpNat)
import GHC.TypeOrd (OrderingI(..))
import qualified GHC.TypeNats as N
import Data.Proxy (Proxy(..))
import Data.Type.Equality ((:~:)(..))
import PreludeCore (TypeSymbol, TypeChar, PromotedNil, PromotedCons)

data Symbol

-- (natVal' and symbolVal' take GHC.Exts' Proxy#, a Proxy here)
natVal' :: KnownNat n => proxy n -> Integer
natVal' = natVal

symbolVal' :: KnownSymbol n => proxy n -> String
symbolVal' = symbolVal

natVal :: KnownNat n => proxy n -> Integer
natVal p = toInteger (fromSNat (sing p))
  where sing :: KnownNat n => proxy n -> SNat n
        sing _ = natSing

newtype SSymbol s = UnsafeSSymbol String

class KnownSymbol n where
  symbolSing :: SSymbol n

fromSSymbol :: SSymbol s -> String
fromSSymbol (UnsafeSSymbol s) = s

-- (as withKnownNat: KnownSymbol n's dictionary is an SSymbol n)
newtype WithKnownSymbol n r = WithKnownSymbol (KnownSymbol n => r)

withKnownSymbol :: forall n r. SSymbol n -> (KnownSymbol n => r) -> r
withKnownSymbol ss k = unsafeCoerce (WithKnownSymbol k :: WithKnownSymbol n r) ss

withSomeSSymbol :: forall r. String -> (forall s. SSymbol s -> r) -> r
withSomeSSymbol s k = k (UnsafeSSymbol s)

symbolVal :: KnownSymbol n => proxy n -> String
symbolVal p = fromSSymbol (sing p)
  where sing :: KnownSymbol n => proxy n -> SSymbol n
        sing _ = symbolSing

-- Computed by the compiler (util/type-utils.mumble's reduce-type-lits-app).
type family AppendSymbol (a :: Symbol) (b :: Symbol) :: Symbol
type family CmpSymbol (a :: Symbol) (b :: Symbol) :: Ordering
type family CmpChar (a :: Char) (b :: Char) :: Ordering
type family ConsSymbol (a :: Char) (b :: Symbol) :: Symbol
type family UnconsSymbol (a :: Symbol) :: Maybe (Char, Symbol)
type family CharToNat (c :: Char) :: Nat
type family NatToChar (n :: Nat) :: Char

someNatVal :: Integer -> Maybe SomeNat
someNatVal n
  | n >= 0    = Just (N.someNatVal (fromInteger n))
  | otherwise = Nothing

-- A string known only at run time.
data SomeSymbol = forall n. KnownSymbol n => SomeSymbol (Proxy n)

someSymbolVal :: String -> SomeSymbol
someSymbolVal s = withSomeSSymbol s (\ss -> withKnownSymbol ss (SomeSymbol (proxyOf ss)))
  where proxyOf :: SSymbol s -> Proxy s
        proxyOf _ = Proxy

someSymbolString :: SomeSymbol -> String
someSymbolString (SomeSymbol p) = symbolVal p

instance Eq SomeSymbol where
  a == b = someSymbolString a == someSymbolString b
instance Ord SomeSymbol where
  compare a b = compare (someSymbolString a) (someSymbolString b)
instance Show SomeSymbol where
  showsPrec p s = showsPrec p (someSymbolString s)
instance Read SomeSymbol where
  readsPrec p xs = [ (someSymbolVal a, ys) | (a, ys) <- readsPrec p xs ]

sameSymbol :: (KnownSymbol a, KnownSymbol b) => proxy1 a -> proxy2 b -> Maybe (a :~: b)
sameSymbol x y
  | symbolVal x == symbolVal y = Just (unsafeCoerce Refl)
  | otherwise                  = Nothing

newtype SChar c = UnsafeSChar Char

class KnownChar n where
  charSing :: SChar n

fromSChar :: SChar c -> Char
fromSChar (UnsafeSChar c) = c

charVal :: KnownChar n => proxy n -> Char
charVal p = fromSChar (sing p)
  where sing :: KnownChar n => proxy n -> SChar n
        sing _ = charSing

charVal' :: KnownChar n => proxy n -> Char
charVal' = charVal

newtype WithKnownChar c r = WithKnownChar (KnownChar c => r)

withKnownChar :: forall c r. SChar c -> (KnownChar c => r) -> r
withKnownChar sc k = unsafeCoerce (WithKnownChar k :: WithKnownChar c r) sc

withSomeSChar :: forall r. Char -> (forall c. SChar c -> r) -> r
withSomeSChar c k = k (UnsafeSChar c)

-- A character known only at run time.
data SomeChar = forall n. KnownChar n => SomeChar (Proxy n)

someCharVal :: Char -> SomeChar
someCharVal c = withSomeSChar c (\sc -> withKnownChar sc (SomeChar (proxyOf sc)))
  where proxyOf :: SChar c -> Proxy c
        proxyOf _ = Proxy

someCharChar :: SomeChar -> Char
someCharChar (SomeChar p) = charVal p

instance Eq SomeChar where
  a == b = someCharChar a == someCharChar b
instance Ord SomeChar where
  compare a b = compare (someCharChar a) (someCharChar b)
instance Show SomeChar where
  showsPrec p c = showsPrec p (someCharChar c)
instance Read SomeChar where
  readsPrec p xs = [ (someCharVal a, ys) | (a, ys) <- readsPrec p xs ]

sameChar :: (KnownChar a, KnownChar b) => proxy1 a -> proxy2 b -> Maybe (a :~: b)
sameChar x y
  | charVal x == charVal y = Just (unsafeCoerce Refl)
  | otherwise              = Nothing

-- the characters of a TypeSymbol, each TypeChar of its code's digits
newtype CharsValue cs = CharsValue String

class KnownChars cs where
  charsValue :: CharsValue cs

instance KnownChars PromotedNil where
  charsValue = CharsValue ""
instance (KnownChar c, KnownChars cs) => KnownChars (PromotedCons c cs) where
  charsValue = consChar charSing charsValue

consChar :: SChar c -> CharsValue cs -> CharsValue (PromotedCons c cs)
consChar (UnsafeSChar c) (CharsValue s) = CharsValue (c : s)

instance KnownChars cs => KnownSymbol (TypeSymbol cs) where
  symbolSing = symbolOf charsValue

symbolOf :: CharsValue cs -> SSymbol (TypeSymbol cs)
symbolOf (CharsValue s) = UnsafeSSymbol s

instance KnownBits bs => KnownChar (TypeChar bs) where
  charSing = charOf bitsValue

charOf :: BitsValue bs -> SChar (TypeChar bs)
charOf (BitsValue n) = UnsafeSChar (toEnum (fromInteger n))

-- Custom type errors: the messages, used promoted ('Text "..."); a
-- TypeError has no equations, so the type stays as it is (the program is
-- rejected for it only when it does not type check otherwise).
infixl 6 :<>:
infixl 5 :$$:

data ErrorMessage
  = Text Symbol
  | forall t. ShowType t
  | ErrorMessage :<>: ErrorMessage
  | ErrorMessage :$$: ErrorMessage

type family TypeError (msg :: ErrorMessage) :: k

-- How two strings, or characters, compare
cmpSymbol :: (KnownSymbol a, KnownSymbol b) => proxy1 a -> proxy2 b -> OrderingI a b
cmpSymbol x y = orderingI (compare (symbolVal x) (symbolVal y))

cmpChar :: (KnownChar a, KnownChar b) => proxy1 a -> proxy2 b -> OrderingI a b
cmpChar x y = orderingI (compare (charVal x) (charVal y))

orderingI :: Ordering -> OrderingI a b
orderingI LT = unsafeCoerce (LTI :: OrderingI 0 1)
orderingI EQ = unsafeCoerce (EQI :: OrderingI 0 0)
orderingI GT = unsafeCoerce (GTI :: OrderingI 1 0)

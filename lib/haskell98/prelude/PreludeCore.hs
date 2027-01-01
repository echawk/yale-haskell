-- Standard types, classes, and instances

module PreludeCore (
    Eq((==), (/=)),
    Ord((<), (<=), (>=), (>), max, min, compare),
    Bounded(minBound, maxBound),
    Num((+), (-), (*), negate, abs, signum, fromInteger),
    Integral(quot, rem, div, mod, quotRem, divMod, even, odd, toInteger,
	     gcdOf),
    Fractional((/), recip, fromRational),
    Floating(pi, exp, log, sqrt, (**), logBase,
	     sin, cos, tan, asin, acos, atan,
	     sinh, cosh, tanh, asinh, acosh, atanh,
	     log1p, expm1, log1pexp, log1mexp),
    Real(toRational),
    RealFrac(properFraction, truncate, round, ceiling, floor),
    RealFloat(floatRadix, floatDigits, floatRange,
	      encodeFloat, decodeFloat, exponent, significand, scaleFloat,
	      isNaN, isInfinite, isDenormalized, isNegativeZero, isIEEE,
	      atan2),
    Ix(range, index, inRange, rangeSize, unsafeIndex, unsafeRangeSize), hopelessIndexError,
    derivedSuccText, derivedPredText, derivedToEnumText,
    Enum(succ, pred, toEnum, fromEnum,
	 enumFrom, enumFromThen, enumFromTo, enumFromThenTo),
    Show(showsPrec, show, showList),
    Read(readsPrec, readList, readPrec, readListPrec), ReadPrec(MkReadPrec),
    ReadS(..), ShowS(..),
--  List type: [_]((:), [])
--  Tuple types: (_,_), (_,_,_), etc.
--  Trivial type: () 
    Bool(True, False),
    Ordering(LT, EQ, GT), Maybe(Nothing, Just), Either(Left, Right),
    Functor(fmap, (<$)), Monad((>>=), (>>), return, fail),
    mapM, mapM_, sequence, sequence_, (=<<),
    Char, Int, Integer, Float, Double,
    Ratio, Complex((:+)), Assoc((:=)), Array,
    String(..), Rational(..),
    -- type-level lists and literals, for GHC.TypeLits (not the Prelude's)
    PromotedNil, PromotedCons, TypeNat, TypeSymbol, TypeChar, TypeB0, TypeB1 )  where

{-#Prelude#-}  -- Indicates definitions of compiler prelude symbols

import PreludePrims
import PreludeText
import PreludeNumeric(readSigned, readSignedDec, showSigned, readDec, showInt,
		      readFloating, showFloat)
import PreludeChar(ord, chr, isSpace, minChar, maxChar)
import PreludeRatio(Ratio, Rational(..), (%))
import PreludeComplex(Complex((:+)))
import PreludeArray(Assoc((:=)), Array, listArray, bounds, elems)
import PreludeList(map, concatMap, dropWhile)

infixr 8  **
infixl 7  *, /, `quot`, `rem`, `div`, `mod`
infixl 6  +, -
infix  4  ==, /=, <, <=, >=, >


infixr 5 :
infixl 1 >>, >>=
infixr 1 =<<

data Int = MkInt
data Integer = MkInteger
data Float = MkFloat
data Double   = MkDouble
data Char = MkChar
-- The constructor order is fixed by the code generator (cons = 0), so a
-- derived Ord would put [] after every non-empty list; Ord is written
-- out below instead.
data List a = a : (List a) | Nil deriving (Eq)
data Arrow a b = MkArrow a b
data UnitType = UnitConstructor deriving (Eq, Ord, Ix)
-- DataKinds' type-level lists (parser/type-parser.mumble); never values
data PromotedNil = PromotedNilC
data PromotedCons a b = PromotedConsC a b
-- type-level literals (parser/type-parser.mumble's type-literal-bits)
data TypeNat bits = TypeNatC bits
data TypeSymbol chars = TypeSymbolC chars
data TypeChar bits = TypeCharC bits
data TypeB0 = TypeB0C
data TypeB1 = TypeB1C

-- Equality and Ordered classes

class  Eq a  where
    (==), (/=)		:: a -> a -> Bool

    x /= y		=  not (x == y)
    x == y		=  not (x /= y)

-- compare is the last method because the runtime builds tuple dictionaries
-- from the method order (src/runtime/tuple-prims.mumble).  Minimal complete
-- definition: compare or (<=).
class  (Eq a) => Ord a  where
    (<), (<=), (>=), (>):: a -> a -> Bool
    max, min		:: a -> a -> a
    compare		:: a -> a -> Ordering

    compare x y | x == y	=  EQ
		| x <= y	=  LT
		| otherwise	=  GT
    x <	 y		=  case compare x y of { LT -> True;  _ -> False }
    x <= y		=  case compare x y of { GT -> False; _ -> True }
    x >	 y		=  case compare x y of { GT -> True;  _ -> False }
    x >= y		=  case compare x y of { LT -> False; _ -> True }

    -- Haskell 98 defaults (total orders).
    max x y | x <= y	=  y
	    | otherwise	=  x
    min x y | x <= y	=  x
	    | otherwise	=  y

data  Ordering  =  LT | EQ | GT  deriving (Eq, Ord, Ix)


-- Bounded class (H98).

class  Bounded a  where
    minBound, maxBound	:: a


-- Numeric classes

class  (Eq a, Show a) => Num a  where
    (+), (-), (*)	:: a -> a -> a
    negate		:: a -> a
    abs, signum		:: a -> a
    fromInteger		:: Integer -> a

    x - y		=  x + negate y
    negate x		=  0 - x

class  (Num a, Ord a) => Real a  where
    toRational		::  a -> Rational

class  (Real a, Enum a) => Integral a  where
    quot, rem, div, mod	:: a -> a -> a
    quotRem, divMod	:: a -> a -> (a,a)
    even, odd		:: a -> Bool
    toInteger		:: a -> Integer
    -- gcd; hidden from programs (globals.mumble's *hidden-prelude-names*)
    gcdOf		:: a -> a -> a

    -- gcd 0 0 is 0, as in Haskell 2010 and GHC (Haskell 98 left it undefined)
    gcdOf x y		=  gcd' (abs x) (abs y)
			   where gcd' x 0  =  x
				 gcd' x y  =  gcd' y (x `rem` y)

    n `quot` d		=  q  where (q,r) = quotRem n d
    n `rem` d		=  r  where (q,r) = quotRem n d
    n `div` d		=  q  where (q,r) = divMod n d
    n `mod` d		=  r  where (q,r) = divMod n d
    divMod n d 		=  if signum r == - signum d then (q-1, r+d) else qr
			   where qr@(q,r) = quotRem n d
    even n		=  n `rem` 2 == 0
    odd			=  not . even

class  (Num a) => Fractional a  where
    (/)			:: a -> a -> a
    recip		:: a -> a
    fromRational	:: Rational -> a

    recip x		=  1 / x
    x / y		=  x * recip y

class  (Fractional a) => Floating a  where
    pi			:: a
    exp, log, sqrt	:: a -> a
    (**), logBase	:: a -> a -> a
    sin, cos, tan	:: a -> a
    asin, acos, atan	:: a -> a
    sinh, cosh, tanh	:: a -> a
    asinh, acosh, atanh :: a -> a
    -- (base's; not the Report's, nor the Prelude's to give)
    log1p, expm1, log1pexp, log1mexp :: a -> a

    log1p x		=  log (1 + x)
    expm1 x		=  exp x - 1
    log1pexp x		=  log1p (exp x)
    log1mexp x		=  log1p (negate (exp x))
    x ** y		=  exp (log x * y)
    logBase x y		=  log y / log x
    sqrt x		=  x ** 0.5
    tan  x		=  sin  x / cos  x
    tanh x		=  sinh x / cosh x

class  (Real a, Fractional a) => RealFrac a  where
    properFraction	:: (Integral b) => a -> (b,a)
    truncate, round	:: (Integral b) => a -> b
    ceiling, floor	:: (Integral b) => a -> b

    truncate x		=  m  where (m,_) = properFraction x
    
    round x		=  let (n,r) = properFraction x
    			       m     = if r < 0 then n - 1 else n + 1
    			   in case signum (abs r - 0.5) of
    				-1 -> n
    			 	0  -> if even n then n else m
    				1  -> m
    
    ceiling x		=  if r > 0 then n + 1 else n
    			   where (n,r) = properFraction x
    
    floor x		=  if r < 0 then n - 1 else n
    			   where (n,r) = properFraction x

class  (RealFrac a, Floating a) => RealFloat a  where
    floatRadix		:: a -> Integer
    floatDigits		:: a -> Int
    floatRange		:: a -> (Int,Int)
    decodeFloat		:: a -> (Integer,Int)
    encodeFloat		:: Integer -> Int -> a
    exponent		:: a -> Int
    significand		:: a -> a
    scaleFloat		:: Int -> a -> a
    isNaN, isInfinite, isDenormalized, isNegativeZero, isIEEE
			:: a -> Bool
    atan2		:: a -> a -> a

    exponent x		=  if m == 0 then 0 else n + floatDigits x
			   where (m,n) = decodeFloat x

    significand x	=  encodeFloat m (- floatDigits x)
			   where (m,_) = decodeFloat x

    scaleFloat		=  encodeScaled

    -- The IEEE predicates are computed with comparisons only, since the
    -- runtime has no float primitives for them and SBCL traps on
    -- overflow and division by zero.
    isNaN x		=  x /= x
    isInfinite x	=  not (isNaN x) && abs x > maxFinite
			   where maxFinite = encodeFloat (floatRadix x ^ d - 1)
							 (snd (floatRange x) - d)
				 d = floatDigits x
    isDenormalized x	=  x /= 0 && abs x < minNormal
			   where minNormal = encodeFloat 1 (fst (floatRange x) - 1)
    isNegativeZero x	=  False
    isIEEE x		=  True

    atan2 y x
      | x > 0		=  atan (y/x)
      | x == 0 && y > 0	=  pi/2
      | x <  0 && y > 0	=  pi + atan (y/x)
      | (x <= 0 && y < 0) ||
	(x <  0 && isNegativeZero y) ||
	(isNegativeZero x && isNegativeZero y)
			= - atan2 (-y) x
      | y == 0 && (x < 0 || isNegativeZero x)
			=  pi	-- must be after the previous test on zero y
      | x == 0 && y == 0	=  y	-- must be after the other double zero tests
      | otherwise	=  x + y -- x or y is a NaN, return a NaN (via +)


-- Index and Enumeration classes

class  (Ord a) => Ix a  where
    range		:: (a,a) -> [a]
    index		:: (a,a) -> a -> Int
    inRange		:: (a,a) -> a -> Bool
    rangeSize		:: (a,a) -> Int
    -- base's, GHC.Ix exports it: the index of one known to be in range
    unsafeIndex		:: (a,a) -> a -> Int
    -- and the size where the last is known to be in range
    unsafeRangeSize	:: (a,a) -> Int

    unsafeRangeSize b@(_,h) = unsafeIndex b h + 1
    -- base's defaults; comparing the bounds would be wrong for tuples
    index b i | inRange b i = unsafeIndex b i
              | otherwise   = hopelessIndexError
    rangeSize b@(l,h) | inRange b h = unsafeIndex b h + 1
                      | otherwise   = 0
    unsafeIndex b i   = index b i

hopelessIndexError	:: Int
hopelessIndexError	=  error "Error in array index"
{-# hopelessIndexError :: Inline #-}

-- The messages of index errors and of derived Enum instances, base's words

indexText		:: (Show a) => String -> (a,a) -> a -> String
indexText t b i		=  "Ix{" ++ t ++ "}.index: Index "
			   ++ showParen True (showsPrec 0 i)
			      (" out of range " ++ showParen True (showsPrec 0 b) "")

derivedSuccText, derivedPredText :: String -> String
derivedSuccText t	=  "succ{" ++ t ++ "}: tried to take `succ' of last tag in enumeration"
derivedPredText t	=  "pred{" ++ t ++ "}: tried to take `pred' of first tag in enumeration"

derivedToEnumText	:: String -> Int -> Int -> String
derivedToEnumText t n m	=  "toEnum{" ++ t ++ "}: tag (" ++ showsPrec 0 n
			   (") is outside of enumeration's range (0," ++ showsPrec 0 m ")")

-- H98: Enum has no Ord superclass.  The defaults for enumFromTo and
-- enumFromThenTo go through Int, as in the Report; instances for types
-- with an ordering (Int, Integer, Char) use defaultEnumFromTo below.

class  Enum a	where
    succ, pred		:: a -> a
    toEnum		:: Int -> a
    fromEnum		:: a -> Int
    enumFrom		:: a -> [a]		-- [n..]
    enumFromThen	:: a -> a -> [a]	-- [n,n'..]
    enumFromTo		:: a -> a -> [a]	-- [n..m]
    enumFromThenTo	:: a -> a -> a -> [a]	-- [n,n'..m]

    succ		= toEnum . (+ 1) . fromEnum
    pred		= toEnum . (subtract 1) . fromEnum
    toEnum _		= error "Prelude.toEnum: not defined for this type"
    fromEnum _		= error "Prelude.fromEnum: not defined for this type"
    enumFrom x		= map toEnum [fromEnum x ..]
    enumFromThen x y	= map toEnum [fromEnum x, fromEnum y ..]
    enumFromTo x y	= map toEnum [fromEnum x .. fromEnum y]
    enumFromThenTo x y z
			= map toEnum [fromEnum x, fromEnum y .. fromEnum z]

defaultEnumFromTo n m	=  takeWhile (<= m) (enumFrom n)
defaultEnumFromThenTo n n' m
			=  takeWhile (if n' >= n then (<= m) else (>= m))
				     (enumFromThen n n')
{-# defaultEnumFromTo :: Inline #-}
{-# defaultEnumFromThenTo :: Inline #-}

-- Show and Read classes.  The method order is the dictionary layout the
-- runtime builds for tuples (src/runtime/tuple-prims.mumble).

type  ReadS a = String -> [(a,String)]
type  ShowS   = String -> String

class  Show a  where
    showsPrec :: Int -> a -> ShowS
    show      :: a -> String
    showList  :: [a] -> ShowS

    showsPrec _ x s = show x ++ s
    show x	= showsPrec 0 x ""
    showList []	= showString "[]"
    showList (x:xs)
		= showChar '[' . shows x . showl xs
		  where showl []     = showChar ']'
			showl (x:xs) = showChar ',' . shows x . showl xs

-- base's ReadPrec methods too, over Yale Haskell's ReadPrec (a reader
-- given the precedence; Text.ParserCombinators.ReadPrec has its
-- operations).  An instance defines readsPrec or readPrec.  The Haskell
-- 98 Prelude does not export them (symbol-table.mumble's
-- *hidden-prelude-names*); Text.Read does.
newtype ReadPrec a = MkReadPrec (Int -> ReadS a)

class  Read a  where
    readsPrec :: Int -> ReadS a
    readList  :: ReadS [a]
    readPrec  :: ReadPrec a
    readListPrec :: ReadPrec [a]

    readsPrec n = case readPrec of MkReadPrec f -> f n
    readPrec = MkReadPrec readsPrec
    readListPrec = MkReadPrec (\_ -> readList)

    readList    = readParen False (\r -> [pr | ("[",s)	<- lex r,
					       pr	<- readl s])
	          where readl  s = [([],t)   | ("]",t)  <- lex s] ++
				   [(x:xs,u) | (x,t)    <- reads s,
					       (xs,u)   <- readl' t]
			readl' s = [([],t)   | ("]",t)  <- lex s] ++
			           [(x:xs,v) | (",",t)  <- lex s,
					       (x,u)	<- reads t,
					       (xs,v)   <- readl' u]


-- Maybe and Either (H98).  The Show and Read instances are written out to get
-- the H98 output format.

data  Maybe a  =  Nothing | Just a	deriving (Eq, Ord)

instance  (Show a) => Show (Maybe a)  where
    showsPrec d Nothing  = showString "Nothing"
    showsPrec d (Just x) = showParen (d > 10)
			     (showString "Just " . showsPrec 11 x)

instance  (Read a) => Read (Maybe a)  where
    readsPrec d r =  readParen False
			(\r -> [(Nothing,s) | ("Nothing",s) <- lex r]) r
		  ++ readParen (d > 10)
			(\r -> [(Just x,t) | ("Just",s) <- lex r,
					     (x,t)	<- readsPrec 11 s]) r

data  Either a b  =  Left a | Right b	deriving (Eq, Ord)

instance  (Show a, Show b) => Show (Either a b)  where
    showsPrec d (Left x)  = showParen (d > 10)
			      (showString "Left " . showsPrec 11 x)
    showsPrec d (Right x) = showParen (d > 10)
			      (showString "Right " . showsPrec 11 x)

instance  (Read a, Read b) => Read (Either a b)  where
    readsPrec d r =  readParen (d > 10)
			(\r -> [(Left x,t) | ("Left",s) <- lex r,
					     (x,t)	<- readsPrec 11 s]) r
		  ++ readParen (d > 10)
			(\r -> [(Right x,t) | ("Right",s) <- lex r,
					      (x,t)	 <- readsPrec 11 s]) r

-- Constructor classes (H98): Functor and Monad, with the instances the
-- Prelude gives for lists and Maybe.  The IO instance is in PreludeIO.

-- base's (<$) too (not exported by the Haskell 98 Prelude:
-- symbol-table.mumble's *hidden-prelude-names*; PreludeModern does)
infixl 4 <$

class  Functor f  where
    fmap		:: (a -> b) -> f a -> f b
    (<$)		:: a -> f b -> f a

    x <$ m		=  fmap (\_ -> x) m

class  Monad m  where
    (>>=)		:: m a -> (a -> m b) -> m b
    (>>)		:: m a -> m b -> m b
    return		:: a -> m a
    fail		:: String -> m a

    m >> k		=  m >>= \_ -> k
    fail s		=  error s

instance  Functor []  where
    fmap		=  map

instance  Monad []  where
    m >>= k		=  concatMap k m
    m >> k		=  concatMap (\_ -> k) m
    return x		=  [x]
    fail s		=  []
    {-# (>>=) :: Inline #-}
    {-# (>>) :: Inline #-}
    {-# return :: Inline #-}

mapM			:: Monad m => (a -> m b) -> [a] -> m [b]
mapM f []		=  return []
mapM f (x:xs)		=  f x >>= \y -> mapM f xs >>= \ys -> return (y:ys)

mapM_			:: Monad m => (a -> m b) -> [a] -> m ()
mapM_ f []		=  return ()
mapM_ f (x:xs)		=  f x >> mapM_ f xs

sequence		:: Monad m => [m a] -> m [a]
sequence []		=  return []
sequence (c:cs)		=  c >>= \x -> sequence cs >>= \xs -> return (x:xs)

sequence_		:: Monad m => [m a] -> m ()
sequence_ []		=  return ()
sequence_ (c:cs)	=  c >> sequence_ cs

(=<<)			:: Monad m => (a -> m b) -> m a -> m b
f =<< x			=  x >>= f

instance  Functor Maybe  where
    fmap f Nothing	=  Nothing
    fmap f (Just x)	=  Just (f x)
    {-# fmap :: Inline #-}

instance  Monad Maybe  where
    (Just x) >>= k	=  k x
    Nothing  >>= k	=  Nothing
    return		=  Just
    fail s		=  Nothing
    {-# (>>=) :: Inline #-}
    {-# return :: Inline #-}

-- Trivial type

-- data  ()  =  ()  deriving (Eq, Ord, Ix, Enum, Bounded)

instance  Show ()  where
    showsPrec p () = showString "()"

instance  Read ()  where
    readsPrec p    = readParen False
    	    	    	    (\r -> [((),t) | ("(",s) <- lex r,
					     (")",t) <- lex s ] )

instance  Enum ()  where
    succ _		=  error "Prelude.Enum.().succ: bad argument"
    pred _		=  error "Prelude.Enum.().pred: bad argument"
    toEnum 0		=  ()
    toEnum _		=  error "Prelude.Enum.().toEnum: bad argument"
    fromEnum ()		=  0
    enumFrom ()		=  [()]
    enumFromThen () ()	=  repeat ()
    enumFromTo () ()	=  [()]
    enumFromThenTo () () () = repeat ()

instance  Bounded ()  where
    minBound		=  ()
    maxBound		=  ()



-- Boolean type

data  Bool  =  False | True	deriving (Eq, Ord, Ix, Show, Read)

-- Enum Bool and Enum Ordering are written out because derived Enum
-- instances do not define toEnum and fromEnum.

instance  Enum Bool  where
    succ False		=  True
    succ True		=  error "Prelude.Enum.Bool.succ: bad argument"
    pred True		=  False
    pred False		=  error "Prelude.Enum.Bool.pred: bad argument"
    toEnum 0		=  False
    toEnum 1		=  True
    toEnum _		=  error "Prelude.Enum.Bool.toEnum: bad argument"
    fromEnum False	=  0
    fromEnum True	=  1
    enumFrom x		=  enumFromTo x True
    enumFromThen x y	=  enumFromThenTo x y (if fromEnum y >= fromEnum x
						  then True else False)
    enumFromTo x y	=  map toEnum [fromEnum x .. fromEnum y]
    enumFromThenTo x y z =  map toEnum [fromEnum x, fromEnum y .. fromEnum z]

instance  Bounded Bool  where
    minBound		=  False
    maxBound		=  True

-- Ordering type (H98)

instance  Enum Ordering  where
    succ LT		=  EQ
    succ EQ		=  GT
    succ GT		=  error "Prelude.Enum.Ordering.succ: bad argument"
    pred GT		=  EQ
    pred EQ		=  LT
    pred LT		=  error "Prelude.Enum.Ordering.pred: bad argument"
    toEnum 0		=  LT
    toEnum 1		=  EQ
    toEnum 2		=  GT
    toEnum _		=  error "Prelude.Enum.Ordering.toEnum: bad argument"
    fromEnum LT		=  0
    fromEnum EQ		=  1
    fromEnum GT		=  2
    enumFrom x		=  enumFromTo x GT
    enumFromThen x y	=  enumFromThenTo x y (if fromEnum y >= fromEnum x
						  then GT else LT)
    enumFromTo x y	=  map toEnum [fromEnum x .. fromEnum y]
    enumFromThenTo x y z =  map toEnum [fromEnum x, fromEnum y .. fromEnum z]

instance  Bounded Ordering  where
    minBound		=  LT
    maxBound		=  GT

instance  Show Ordering  where
    showsPrec p LT	=  showString "LT"
    showsPrec p EQ	=  showString "EQ"
    showsPrec p GT	=  showString "GT"

instance  Read Ordering  where
    readsPrec p r	=  [(LT,s) | ("LT",s) <- lex r] ++
			   [(EQ,s) | ("EQ",s) <- lex r] ++
			   [(GT,s) | ("GT",s) <- lex r]


-- Character type

instance  Eq Char  where
    (==)		=  primEqChar
    (/=)                =  primNeqChar

instance  Ord Char  where
    -- direct, not the class default through == and <=
    {-# compare :: Inline #-}
    compare x y | primLsChar x y = LT
                | primEqChar x y = EQ
                | otherwise    = GT
    (<)                 =  primLsChar
    (<=)		=  primLeChar
    (>)                 =  primGtChar
    (>=)                =  primGeChar

instance  Ix Char  where
    range (c,c')	=  [c..c']
    {-# unsafeIndex :: Inline #-}
    index b@(c,c') ci
	| inRange b ci	=  ord ci - ord c
	| otherwise	=  error (indexText "Char" b ci)
    unsafeIndex (c,_) ci =  ord ci - ord c
    inRange (c,c') ci	=  ord c <= i && i <= ord c'
			   where i = ord ci
    rangeSize (c,c')	=  if c <= c' then ord c' - ord c + 1 else 0
    {-# range :: Inline #-}
    {-# rangeSize :: Inline #-}
    {-# index :: Inline #-}
    {-# inRange :: Inline #-}

instance  Enum Char  where
    succ c		= if c == maxChar
			    then error "Prelude.Enum.Char.succ: bad argument"
			    else chr (ord c + 1)
    pred c		= if c == minChar
			    then error "Prelude.Enum.Char.pred: bad argument"
			    else chr (ord c - 1)
    toEnum		= chr
    fromEnum		= ord
    enumFrom		= charEnumFrom
    enumFromThen        = charEnumFromThen
    enumFromTo          = defaultEnumFromTo
    enumFromThenTo      = defaultEnumFromThenTo
    {-# enumFrom :: Inline #-}
    {-# enumFromThen :: Inline #-}
    {-# enumFromTo :: Inline #-}
    {-# enumFromThenTo :: Inline #-}

instance  Bounded Char  where
    minBound		=  minChar
    maxBound		=  maxChar

charEnumFrom c		=  map chr [ord c .. ord maxChar]
charEnumFromThen c c'	=  map chr [ord c, ord c' .. ord lastChar]
			   where lastChar = if c' < c then minChar else maxChar
{-# charEnumFrom :: Inline #-}
{-# charEnumFromThen :: Inline #-}

instance  Show Char  where
    showsPrec p '\'' = showString "'\\''"
    showsPrec p c    = showChar '\'' . showLitChar c . showChar '\''

    showList cs = showChar '"' . showl cs
		 where showl ""       = showChar '"'
		       showl ('"':cs) = showString "\\\"" . showl cs
		       showl (c:cs)   = showLitChar c . showl cs

instance  Read Char  where
    readsPrec p      = readParen False
    	    	    	    (\r -> [(c,t) | ('\'':s,t)<- lex r,
					    (c,_)     <- readLitChar s])

    readList = readParen False (\r -> [(l,t) | ('"':s, t) <- lex r,
					       (l,_)      <- readl s ])
	       where readl ('"':s)	= [("",s)]
		     readl ('\\':'&':s)	= readl s
		     readl ('\\':c:s) | isSpace c	-- a gap
					= case dropWhile isSpace s of
					    ('\\':t) -> readl t
					    _	     -> []
		     readl s		= [(c:cs,u) | (c ,t) <- readLitChar s,
						      (cs,u) <- readl t	      ]

type  String = [Char]


-- Standard Integral types

instance  Eq Int  where
    (==)		=  primEqInt
    (/=)                =  primNeqInt

instance  Eq Integer  where
    (==)		=  primEqInteger
    (/=)                =  primNeqInteger

instance  Ord Int  where
    -- direct, not the class default through == and <=
    {-# compare :: Inline #-}
    compare x y | primLsInt x y = LT
                | primEqInt x y = EQ
                | otherwise    = GT
    (<)                 =  primLsInt
    (<=)		=  primLeInt
    (>)                 =  primGtInt
    (>=)                =  primGeInt
    max                 =  primIntMax
    min                 =  primIntMin

instance  Ord Integer  where
    -- direct, not the class default through == and <=
    {-# compare :: Inline #-}
    compare x y | primLsInteger x y = LT
                | primEqInteger x y = EQ
                | otherwise    = GT
    (<)                 =  primLsInteger
    (<=)		=  primLeInteger
    (>)                 =  primGtInteger
    (>=)                =  primGeInteger
    max                 =  primIntegerMax
    min                 =  primIntegerMin

instance  Num Int  where
    (+)			=  primPlusInt
    (-)                 =  primMinusInt
    negate		=  primNegInt
    (*)			=  primMulInt
    abs			=  primAbsInt
    signum		=  signumReal
    fromInteger		=  primIntegerToInt

instance  Num Integer  where
    (+)			=  primPlusInteger
    (-)                 =  primMinusInteger
    negate		=  primNegInteger
    (*)			=  primMulInteger
    abs			=  primAbsInteger
    signum		=  signumReal
    fromInteger x	=  x
    
-- (0.0, -0.0 and a NaN are themselves)
signumReal x | x > 0	 =  1
	     | x < 0	 = -1
	     | otherwise =  x

instance  Real Int  where
    toRational x	=  toInteger x % 1

instance  Real Integer	where
    toRational x	=  x % 1

instance  Integral Int	where
    quot		=  primQuotInt
    rem			=  primRemInt
    div			=  primDivInt
    mod			=  primModInt
    quotRem		=  primQuotRemInt
    divMod		=  primDivModInt
    even		=  primEvenInt
    odd			=  primOddInt
    toInteger		=  primIntToInteger
    gcdOf		=  primGcdInt

instance  Integral Integer  where
    quot		=  primQuotInteger
    rem			=  primRemInteger
    div			=  primDivInteger
    mod			=  primModInteger
    quotRem		=  primQuotRemInteger
    divMod		=  primDivModInteger
    even		=  primEvenInteger
    odd			=  primOddInteger
    toInteger x		=  x
    gcdOf		=  primGcdInteger

instance  Ix Int  where
    range (m,n)		=  [m..n]
    {-# unsafeIndex :: Inline #-}
    index b@(m,n) i
	| inRange b i	=  i - m
	| otherwise	=  error (indexText "Int" b i)
    unsafeIndex (m,_) i	=  i - m
    inRange (m,n) i	=  m <= i && i <= n
    rangeSize (m,n)	=  if m <= n then n - m + 1 else 0
    {-# range :: Inline #-}
    {-# rangeSize :: Inline #-}
    {-# index :: Inline #-}
    {-# inRange :: Inline #-}

instance  Ix Integer  where
    range (m,n)		=  [m..n]
    {-# unsafeIndex :: Inline #-}
    index b@(m,n) i
	| inRange b i	=  fromInteger (i - m)
	| otherwise	=  error (indexText "Integer" b i)
    unsafeIndex (m,_) i	=  fromInteger (i - m)
    inRange (m,n) i	=  m <= i && i <= n
    rangeSize (m,n)	=  if m <= n then fromInteger (n - m) + 1 else 0
    {-# range :: Inline #-}
    {-# rangeSize :: Inline #-}
    {-# index :: Inline #-}
    {-# inRange :: Inline #-}

instance  Enum Int  where
    succ x		=  if x == maxInt
			     then error "Prelude.Enum.succ{Int}: tried to take `succ' of maxBound"
			     else x + 1
    pred x		=  if x == minInt
			     then error "Prelude.Enum.pred{Int}: tried to take `pred' of minBound"
			     else x - 1
    toEnum x		=  x
    fromEnum x		=  x
    enumFrom		=  numericEnumFrom
    enumFromThen	=  numericEnumFromThen
    enumFromTo          = defaultEnumFromTo
    enumFromThenTo      = defaultEnumFromThenTo
    {-# enumFrom :: Inline #-}
    {-# enumFromThen :: Inline #-}
    {-# enumFromTo :: Inline #-}
    {-# enumFromThenTo :: Inline #-}

instance  Bounded Int  where
    minBound		=  minInt
    maxBound		=  maxInt

instance  Enum Integer  where
    succ x		=  x + 1
    pred x		=  x - 1
    toEnum x		=  primIntToInteger x
    fromEnum x		=  primIntegerToInt x
    enumFrom		=  numericEnumFrom
    enumFromThen	=  numericEnumFromThen
    enumFromTo          = defaultEnumFromTo
    enumFromThenTo      = defaultEnumFromThenTo
    {-# enumFrom :: Inline #-}
    {-# enumFromThen :: Inline #-}
    {-# enumFromTo :: Inline #-}
    {-# enumFromThenTo :: Inline #-}

numericEnumFrom		:: (Real a) => a -> [a]
numericEnumFromThen	:: (Real a) => a -> a -> [a]
numericEnumFrom		=  iterate (+1)
numericEnumFromThen n m	=  iterate (+(m-n)) n

{-# numericEnumFrom :: Inline #-}
{-# numericEnumFromThen :: Inline #-}

-- H98 semantics for Fractional enumerations: go half a step past the
-- limit.
numericEnumFromTo	:: (Real a, Fractional a) => a -> a -> [a]
numericEnumFromTo n m	=  takeWhile (<= m + 1/2) (numericEnumFrom n)

numericEnumFromThenTo	:: (Real a, Fractional a) => a -> a -> a -> [a]
numericEnumFromThenTo e1 e2 e3
			=  takeWhile p (numericEnumFromThen e1 e2)
			   where mid = (e2 - e1) / 2
				 p | e2 >= e1  = (<= e3 + mid)
				   | otherwise = (>= e3 + mid)


-- Show Int and Integer print with Lisp (much faster than digit by digit
-- for big Integers); showSigned's parentheses are kept.
instance  Show Int  where
    showsPrec p n r
	| n < 0 && p > 6	= '(' : primShowsInt n (')' : r)
	| otherwise		= primShowsInt n r

instance  Read Int  where
    readsPrec p		= readSignedDec

minInt, maxInt	:: Int
minInt		=  primMinInt
maxInt		=  primMaxInt

instance  Show Integer  where
    showsPrec p n r
	| n < 0 && p > 6	= '(' : primShowsInteger n (')' : r)
	| otherwise		= primShowsInteger n r

instance  Read Integer  where
    readsPrec p 	= readSignedDec


-- Standard Floating types

instance  Eq Float  where
    (==)		=  primEqFloat
    (/=)                =  primNeqFloat

instance  Eq Double  where
    (==)		=  primEqDouble
    (/=)                =  primNeqDouble

instance  Ord Float  where
    -- direct, not the class default through == and <=
    {-# compare :: Inline #-}
    compare x y | primLsFloat x y = LT
                | primEqFloat x y = EQ
                | otherwise    = GT
    (<)                 =  primLsFloat
    (<=)		=  primLeFloat
    (>)                 =  primGtFloat
    (>=)                =  primGeFloat
    max                 =  primFloatMax
    min                 =  primFloatMin

instance  Ord Double  where
    -- direct, not the class default through == and <=
    {-# compare :: Inline #-}
    compare x y | primLsDouble x y = LT
                | primEqDouble x y = EQ
                | otherwise    = GT
    (<)                 =  primLsDouble
    (<=)		=  primLeDouble
    (>)                 =  primGtDouble
    (>=)                =  primGeDouble
    max                 =  primDoubleMax
    min                 =  primDoubleMin

instance  Num Float  where
    (+)			=  primPlusFloat
    (-)                 =  primMinusFloat
    negate		=  primNegFloat
    (*)			=  primMulFloat
    abs			=  primAbsFloat
    signum		=  signumReal
    fromInteger n	=  encodeFloat n 0

instance  Num Double  where
    (+)			=  primPlusDouble
    (-)                 =  primMinusDouble
    negate		=  primNegDouble
    (*)			=  primMulDouble
    abs			=  primAbsDouble
    signum		=  signumReal
    fromInteger n	=  encodeFloat n 0

instance  Real Float  where
    toRational		=  primFloatToRational

instance  Real Double  where
    toRational		=  primDoubleToRational

-- realFloatToRational x	=  (m%1)*(b%1)^^n
--	 		   where (m,n) = decodeFloat x
-- 				 b     = floatRadix  x

instance  Fractional Float  where
    (/)			=  primDivFloat
    fromRational        =  primRationalToFloat
--    fromRational	=  rationalToRealFloat

instance  Fractional Double  where
    (/)			=  primDivDouble
    fromRational        =  primRationalToDouble
--    fromRational	=  rationalToRealFloat

-- rationalToRealFloat x	= x'
--         where x'    = f e
--               f e   = if e' == e then y else f e'
--                       where y      = encodeFloat (round (x * (1%b)^^e)) e
--                             (_,e') = decodeFloat y
--               (_,e) = decodeFloat (fromInteger (numerator x) `asTypeOf` x'
--                                         / fromInteger (denominator x))
--               b     = floatRadix x'

instance  Floating Float  where
    pi			=  primPiFloat
    exp			=  primExpFloat
    log			=  primLogFloat
    sqrt		=  primSqrtFloat
    (**)		=  primPowFloat
    sin			=  primSinFloat
    cos			=  primCosFloat
    tan			=  primTanFloat
    asin		=  primAsinFloat
    acos		=  primAcosFloat
    atan		=  primAtanFloat
    sinh		=  primSinhFloat
    cosh		=  primCoshFloat
    tanh		=  primTanhFloat
    asinh		=  primAsinhFloat
    acosh		=  primAcoshFloat
    atanh		=  primAtanhFloat
    log1p		=  log1pReal
    expm1		=  expm1Real

instance  Floating Double  where
    pi			=  primPiDouble
    exp			=  primExpDouble
    log			=  primLogDouble
    sqrt		=  primSqrtDouble
    (**)		=  primPowDouble
    sin			=  primSinDouble
    cos			=  primCosDouble
    tan			=  primTanDouble
    asin		=  primAsinDouble
    acos		=  primAcosDouble
    atan		=  primAtanDouble
    sinh		=  primSinhDouble
    cosh		=  primCoshDouble
    tanh		=  primTanhDouble
    asinh		=  primAsinhDouble
    acosh		=  primAcoshDouble
    atanh		=  primAtanhDouble
    log1p		=  log1pReal
    expm1		=  expm1Real

-- log (1 + x) and exp x - 1, accurate near 0
log1pReal, expm1Real :: RealFloat a => a -> a
log1pReal x
  | x == 0 = x
  | isNaN x = x
  | u == 1 = x
  | isInfinite u = log u
  | True = log u * x / (u - 1)
  where u = 1 + x
expm1Real x
  | x == 0 = x
  | isNaN x = x
  | abs x < 0.5 = let h = x / 2 in 2 * sinh h * exp h
  | True = exp x - 1


-- scaleFloat for any type and any count
encodeScaled		:: RealFloat a => Int -> a -> a
encodeScaled k x	=  if x == 0 || isNaN x || isInfinite x then x
			   else encodeFloat m (n+k)
			   where (m,n) = decodeFloat x

instance  RealFrac Float  where
    properFraction x	=  (fromInteger (primTruncateFloat x), primFractionFloat x)
    truncate x		=  fromInteger (primTruncateFloat x)
    round x		=  fromInteger (primRoundFloat x)
    ceiling x		=  fromInteger (primCeilingFloat x)
    floor x		=  fromInteger (primFloorFloat x)

instance  RealFrac Double  where
    properFraction x	=  (fromInteger (primTruncateDouble x), primFractionDouble x)
    truncate x		=  fromInteger (primTruncateDouble x)
    round x		=  fromInteger (primRoundDouble x)
    ceiling x		=  fromInteger (primCeilingDouble x)
    floor x		=  fromInteger (primFloorDouble x)

instance  RealFloat Float  where
    floatRadix _	=  primFloatRadix
    floatDigits _	=  primFloatDigits
    floatRange _	=  (primFloatMinExp + primFloatDigits - 1, primFloatMaxExp)
    decodeFloat		=  primDecodeFloat
    encodeFloat		=  primEncodeFloat
    isNegativeZero x	=  x == 0 && primFloatSignFloat x < 0
    exponent		=  primExponentFloat
    scaleFloat k x	=  if k >= -126 && k <= 127 then x * primTwoToFloat k
			   else encodeScaled k x
    isNaN		=  primIsNaNFloat
    isInfinite		=  primIsInfiniteFloat
    isDenormalized	=  primIsDenormalizedFloat

instance  RealFloat Double  where
    floatRadix _	=  primDoubleRadix
    floatDigits	_	=  primDoubleDigits
    floatRange _	=  (primDoubleMinExp + primDoubleDigits - 1, primDoubleMaxExp)
    decodeFloat		=  primDecodeDouble
    encodeFloat		=  primEncodeDouble
    isNegativeZero x	=  x == 0 && primFloatSignDouble x < 0
    exponent		=  primExponentDouble
    scaleFloat k x	=  if k >= -1022 && k <= 1023 then x * primTwoToDouble k
			   else encodeScaled k x
    isNaN		=  primIsNaNDouble
    isInfinite		=  primIsInfiniteDouble
    isDenormalized	=  primIsDenormalizedDouble

instance  Enum Float  where
    succ x		=  x + 1
    pred x		=  x - 1
    toEnum		=  fromIntegral
    fromEnum		=  truncate
    enumFrom		=  numericEnumFrom
    enumFromThen	=  numericEnumFromThen
    enumFromTo          =  numericEnumFromTo
    enumFromThenTo      =  numericEnumFromThenTo
    {-# enumFrom :: Inline #-}
    {-# enumFromThen :: Inline #-}
    {-# enumFromTo :: Inline #-}
    {-# enumFromThenTo :: Inline #-}

instance  Enum Double  where
    succ x		=  x + 1
    pred x		=  x - 1
    toEnum		=  fromIntegral
    fromEnum		=  truncate
    enumFrom		=  numericEnumFrom
    enumFromThen	=  numericEnumFromThen
    enumFromTo          =  numericEnumFromTo
    enumFromThenTo      =  numericEnumFromThenTo
    {-# enumFrom :: Inline #-}
    {-# enumFromThen :: Inline #-}
    {-# enumFromTo :: Inline #-}
    {-# enumFromThenTo :: Inline #-}

instance  Show Float  where
    showsPrec		= showSignedFloat

instance  Read Float  where
    readsPrec p		= readFloating

instance  Show Double  where
    showsPrec		= showSignedFloat

instance  Read Double  where
    readsPrec p		= readFloating


showSignedFloat		:: (RealFloat a) => Int -> a -> ShowS
showSignedFloat p x
	| x < 0 || isNegativeZero x
			= showParen (p > 6) (showChar '-' . showFloat (-x))
	| otherwise	= showFloat x

-- Lists

-- data  [a]  =  [] | a : [a]  deriving (Eq, Ord)

instance  (Ord a) => Ord [a]  where
    -- (compare, and the rest by it: each element is looked at once)
    compare []     []	=  EQ
    compare []     (_:_)	=  LT
    compare (_:_)  []	=  GT
    compare (x:xs) (y:ys) =  case compare x y of { EQ -> compare xs ys; o -> o }

instance  (Show a) => Show [a]  where
    showsPrec p		= showList

instance  (Read a) => Read [a]  where
    readsPrec p		= readList


-- Tuples

-- Tuple instances of Eq, Ord, Ix, Bounded, Show and Read are built by the
-- runtime for every arity (src/runtime/tuple-prims.mumble, PreludeTuple),
-- unless the instance is below.

-- Tuples up to seven components: instances as GHC derives them, so that their
-- comparisons are ordinary code the optimizer can specialize and inline.
-- Larger tuples get the generic instances built at run time
-- (src/compiler/util/instance-manager.mumble, PreludeTuple).

instance (Eq a, Eq b) => Eq (a, b) where
  (a, b) == (c, d) = a == c && b == d
  (a, b) /= (c, d) = a /= c || b /= d
  {-# (==) :: Inline #-}

instance (Ord a, Ord b) => Ord (a, b) where
  compare (a, b) (c, d) = case compare a c of { EQ -> compare b d; o -> o }
  (a, b) <  (c, d) = case compare a c of { LT -> True; EQ -> b < d; GT -> False }
  x <= y = not (y < x)
  x >  y = y < x
  x >= y = not (x < y)

-- Ix of tuples up to five components, those of the Report, is ordinary code
-- too: an array indexed by (Int, Int) then finds its elements without
-- building a dictionary and calling through it for each component.  (index
-- repeats unsafeIndex's body: matched twice, the bounds would be taken apart
-- twice at each use.)

instance (Ix a, Ix b) => Ix (a, b) where
  range ((l1, l2), (u1, u2)) =
    [(i1, i2) | i1 <- range (l1, u1), i2 <- range (l2, u2)]
  index ((l1, l2), (u1, u2)) (i1, i2)
    | inRange (l1, u1) i1 && inRange (l2, u2) i2 =
        unsafeIndex (l1, u1) i1 * (unsafeIndex (l2, u2) u2 + 1) + unsafeIndex (l2, u2) i2
    | otherwise = hopelessIndexError
  unsafeIndex ((l1, l2), (u1, u2)) (i1, i2) =
    unsafeIndex (l1, u1) i1 * (unsafeIndex (l2, u2) u2 + 1) + unsafeIndex (l2, u2) i2
  inRange ((l1, l2), (u1, u2)) (i1, i2) =
    inRange (l1, u1) i1 && inRange (l2, u2) i2
  rangeSize ((l1, l2), (u1, u2)) =
    rangeSize (l1, u1) * rangeSize (l2, u2)
  {-# index :: Inline #-}
  {-# unsafeIndex :: Inline #-}
  {-# inRange :: Inline #-}
  {-# rangeSize :: Inline #-}

instance (Ix a, Ix b, Ix c) => Ix (a, b, c) where
  range ((l1, l2, l3), (u1, u2, u3)) =
    [(i1, i2, i3) | i1 <- range (l1, u1), i2 <- range (l2, u2), i3 <- range (l3, u3)]
  index ((l1, l2, l3), (u1, u2, u3)) (i1, i2, i3)
    | inRange (l1, u1) i1 && inRange (l2, u2) i2 && inRange (l3, u3) i3 =
        (unsafeIndex (l1, u1) i1 * (unsafeIndex (l2, u2) u2 + 1) + unsafeIndex (l2, u2) i2) * (unsafeIndex (l3, u3) u3 + 1) + unsafeIndex (l3, u3) i3
    | otherwise = hopelessIndexError
  unsafeIndex ((l1, l2, l3), (u1, u2, u3)) (i1, i2, i3) =
    (unsafeIndex (l1, u1) i1 * (unsafeIndex (l2, u2) u2 + 1) + unsafeIndex (l2, u2) i2) * (unsafeIndex (l3, u3) u3 + 1) + unsafeIndex (l3, u3) i3
  inRange ((l1, l2, l3), (u1, u2, u3)) (i1, i2, i3) =
    inRange (l1, u1) i1 && inRange (l2, u2) i2 && inRange (l3, u3) i3
  rangeSize ((l1, l2, l3), (u1, u2, u3)) =
    rangeSize (l1, u1) * rangeSize (l2, u2) * rangeSize (l3, u3)
  {-# index :: Inline #-}
  {-# unsafeIndex :: Inline #-}
  {-# inRange :: Inline #-}
  {-# rangeSize :: Inline #-}

instance (Ix a, Ix b, Ix c, Ix d) => Ix (a, b, c, d) where
  range ((l1, l2, l3, l4), (u1, u2, u3, u4)) =
    [(i1, i2, i3, i4) | i1 <- range (l1, u1), i2 <- range (l2, u2), i3 <- range (l3, u3), i4 <- range (l4, u4)]
  index ((l1, l2, l3, l4), (u1, u2, u3, u4)) (i1, i2, i3, i4)
    | inRange (l1, u1) i1 && inRange (l2, u2) i2 && inRange (l3, u3) i3 && inRange (l4, u4) i4 =
        ((unsafeIndex (l1, u1) i1 * (unsafeIndex (l2, u2) u2 + 1) + unsafeIndex (l2, u2) i2) * (unsafeIndex (l3, u3) u3 + 1) + unsafeIndex (l3, u3) i3) * (unsafeIndex (l4, u4) u4 + 1) + unsafeIndex (l4, u4) i4
    | otherwise = hopelessIndexError
  unsafeIndex ((l1, l2, l3, l4), (u1, u2, u3, u4)) (i1, i2, i3, i4) =
    ((unsafeIndex (l1, u1) i1 * (unsafeIndex (l2, u2) u2 + 1) + unsafeIndex (l2, u2) i2) * (unsafeIndex (l3, u3) u3 + 1) + unsafeIndex (l3, u3) i3) * (unsafeIndex (l4, u4) u4 + 1) + unsafeIndex (l4, u4) i4
  inRange ((l1, l2, l3, l4), (u1, u2, u3, u4)) (i1, i2, i3, i4) =
    inRange (l1, u1) i1 && inRange (l2, u2) i2 && inRange (l3, u3) i3 && inRange (l4, u4) i4
  rangeSize ((l1, l2, l3, l4), (u1, u2, u3, u4)) =
    rangeSize (l1, u1) * rangeSize (l2, u2) * rangeSize (l3, u3) * rangeSize (l4, u4)

instance (Ix a, Ix b, Ix c, Ix d, Ix e) => Ix (a, b, c, d, e) where
  range ((l1, l2, l3, l4, l5), (u1, u2, u3, u4, u5)) =
    [(i1, i2, i3, i4, i5) | i1 <- range (l1, u1), i2 <- range (l2, u2), i3 <- range (l3, u3), i4 <- range (l4, u4), i5 <- range (l5, u5)]
  index ((l1, l2, l3, l4, l5), (u1, u2, u3, u4, u5)) (i1, i2, i3, i4, i5)
    | inRange (l1, u1) i1 && inRange (l2, u2) i2 && inRange (l3, u3) i3 && inRange (l4, u4) i4 && inRange (l5, u5) i5 =
        (((unsafeIndex (l1, u1) i1 * (unsafeIndex (l2, u2) u2 + 1) + unsafeIndex (l2, u2) i2) * (unsafeIndex (l3, u3) u3 + 1) + unsafeIndex (l3, u3) i3) * (unsafeIndex (l4, u4) u4 + 1) + unsafeIndex (l4, u4) i4) * (unsafeIndex (l5, u5) u5 + 1) + unsafeIndex (l5, u5) i5
    | otherwise = hopelessIndexError
  unsafeIndex ((l1, l2, l3, l4, l5), (u1, u2, u3, u4, u5)) (i1, i2, i3, i4, i5) =
    (((unsafeIndex (l1, u1) i1 * (unsafeIndex (l2, u2) u2 + 1) + unsafeIndex (l2, u2) i2) * (unsafeIndex (l3, u3) u3 + 1) + unsafeIndex (l3, u3) i3) * (unsafeIndex (l4, u4) u4 + 1) + unsafeIndex (l4, u4) i4) * (unsafeIndex (l5, u5) u5 + 1) + unsafeIndex (l5, u5) i5
  inRange ((l1, l2, l3, l4, l5), (u1, u2, u3, u4, u5)) (i1, i2, i3, i4, i5) =
    inRange (l1, u1) i1 && inRange (l2, u2) i2 && inRange (l3, u3) i3 && inRange (l4, u4) i4 && inRange (l5, u5) i5
  rangeSize ((l1, l2, l3, l4, l5), (u1, u2, u3, u4, u5)) =
    rangeSize (l1, u1) * rangeSize (l2, u2) * rangeSize (l3, u3) * rangeSize (l4, u4) * rangeSize (l5, u5)

-- Show of tuples, too: a print of a list of pairs showed each through the
-- dictionaries of its components, looked up by number.

instance (Show a, Show b) => Show (a, b) where
  showsPrec _ (a, b) s =
    '(' : showsPrec 0 a (',' : showsPrec 0 b (')' : s))

instance (Show a, Show b, Show c) => Show (a, b, c) where
  showsPrec _ (a, b, c) s =
    '(' : showsPrec 0 a (',' : showsPrec 0 b (',' : showsPrec 0 c (')' : s)))

instance (Show a, Show b, Show c, Show d) => Show (a, b, c, d) where
  showsPrec _ (a, b, c, d) s =
    '(' : showsPrec 0 a (',' : showsPrec 0 b (',' : showsPrec 0 c (',' : showsPrec 0 d (')' : s))))

instance (Show a, Show b, Show c, Show d, Show e) => Show (a, b, c, d, e) where
  showsPrec _ (a, b, c, d, e) s =
    '(' : showsPrec 0 a (',' : showsPrec 0 b (',' : showsPrec 0 c (',' : showsPrec 0 d (',' : showsPrec 0 e (')' : s)))))

instance (Show a, Show b, Show c, Show d, Show e, Show f) => Show (a, b, c, d, e, f) where
  showsPrec _ (a, b, c, d, e, f) s =
    '(' : showsPrec 0 a (',' : showsPrec 0 b (',' : showsPrec 0 c (',' : showsPrec 0 d (',' : showsPrec 0 e (',' : showsPrec 0 f (')' : s))))))

instance (Show a, Show b, Show c, Show d, Show e, Show f, Show g) => Show (a, b, c, d, e, f, g) where
  showsPrec _ (a, b, c, d, e, f, g) s =
    '(' : showsPrec 0 a (',' : showsPrec 0 b (',' : showsPrec 0 c (',' : showsPrec 0 d (',' : showsPrec 0 e (',' : showsPrec 0 f (',' : showsPrec 0 g (')' : s)))))))

instance (Eq a, Eq b, Eq c) => Eq (a, b, c) where
  (a, b, c) == (d, e, f) = a == d && b == e && c == f
  (a, b, c) /= (d, e, f) = a /= d || b /= e || c /= f

instance (Ord a, Ord b, Ord c) => Ord (a, b, c) where
  compare (a, b, c) (d, e, f) =
    case compare a d of
      EQ -> case compare b e of { EQ -> compare c f; o -> o }
      o -> o
  x <  y = compare x y == LT
  x <= y = compare y x /= LT
  x >  y = compare y x == LT
  x >= y = compare x y /= LT

instance (Eq a, Eq b, Eq c, Eq d) => Eq (a, b, c, d) where
  (x1, x2, x3, x4) == (y1, y2, y3, y4) =
    x1 == y1 && x2 == y2 && x3 == y3 && x4 == y4
  x /= y = not (x == y)

instance (Ord a, Ord b, Ord c, Ord d) => Ord (a, b, c, d) where
  compare (x1, x2, x3, x4) (y1, y2, y3, y4) =
    case compare x1 y1 of { EQ -> case compare x2 y2 of { EQ -> case compare x3 y3 of { EQ -> compare x4 y4; o -> o }; o -> o }; o -> o }
  x <  y = compare x y == LT
  x <= y = compare y x /= LT
  x >  y = compare y x == LT
  x >= y = compare x y /= LT

instance (Eq a, Eq b, Eq c, Eq d, Eq e) => Eq (a, b, c, d, e) where
  (x1, x2, x3, x4, x5) == (y1, y2, y3, y4, y5) =
    x1 == y1 && x2 == y2 && x3 == y3 && x4 == y4 && x5 == y5
  x /= y = not (x == y)

instance (Ord a, Ord b, Ord c, Ord d, Ord e) => Ord (a, b, c, d, e) where
  compare (x1, x2, x3, x4, x5) (y1, y2, y3, y4, y5) =
    case compare x1 y1 of { EQ -> case compare x2 y2 of { EQ -> case compare x3 y3 of { EQ -> case compare x4 y4 of { EQ -> compare x5 y5; o -> o }; o -> o }; o -> o }; o -> o }
  x <  y = compare x y == LT
  x <= y = compare y x /= LT
  x >  y = compare y x == LT
  x >= y = compare x y /= LT

instance (Eq a, Eq b, Eq c, Eq d, Eq e, Eq f) => Eq (a, b, c, d, e, f) where
  (x1, x2, x3, x4, x5, x6) == (y1, y2, y3, y4, y5, y6) =
    x1 == y1 && x2 == y2 && x3 == y3 && x4 == y4 && x5 == y5 && x6 == y6
  x /= y = not (x == y)

instance (Ord a, Ord b, Ord c, Ord d, Ord e, Ord f) => Ord (a, b, c, d, e, f) where
  compare (x1, x2, x3, x4, x5, x6) (y1, y2, y3, y4, y5, y6) =
    case compare x1 y1 of { EQ -> case compare x2 y2 of { EQ -> case compare x3 y3 of { EQ -> case compare x4 y4 of { EQ -> case compare x5 y5 of { EQ -> compare x6 y6; o -> o }; o -> o }; o -> o }; o -> o }; o -> o }
  x <  y = compare x y == LT
  x <= y = compare y x /= LT
  x >  y = compare y x == LT
  x >= y = compare x y /= LT

instance (Eq a, Eq b, Eq c, Eq d, Eq e, Eq f, Eq g) => Eq (a, b, c, d, e, f, g) where
  (x1, x2, x3, x4, x5, x6, x7) == (y1, y2, y3, y4, y5, y6, y7) =
    x1 == y1 && x2 == y2 && x3 == y3 && x4 == y4 && x5 == y5 && x6 == y6 && x7 == y7
  x /= y = not (x == y)

instance (Ord a, Ord b, Ord c, Ord d, Ord e, Ord f, Ord g) => Ord (a, b, c, d, e, f, g) where
  compare (x1, x2, x3, x4, x5, x6, x7) (y1, y2, y3, y4, y5, y6, y7) =
    case compare x1 y1 of { EQ -> case compare x2 y2 of { EQ -> case compare x3 y3 of { EQ -> case compare x4 y4 of { EQ -> case compare x5 y5 of { EQ -> case compare x6 y6 of { EQ -> compare x7 y7; o -> o }; o -> o }; o -> o }; o -> o }; o -> o }; o -> o }
  x <  y = compare x y == LT
  x <= y = compare y x /= LT
  x >  y = compare y x == LT
  x >= y = compare x y /= LT

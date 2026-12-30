-- Numeric functions: the Haskell 98 Numeric library.  The Prelude
-- uses these for the Show and Read instances of the numeric types.
--
-- From the Haskell 98 Report, libraries/code/Numeric.hs:
--   The authors intend this Report to belong to the entire Haskell
--   community, and so we grant permission to copy and distribute it for
--   any purpose, provided that it is reproduced in its entirety,
--   including this Notice.  Modified versions of this Report may also be
--   copied and distributed for any purpose, provided that the modified
--   version is clearly presented as such, and that it does not claim to
--   be a definition of the language Haskell 98.
-- Modified for Yale Haskell: module name and imports.

module PreludeNumeric (fromRat,
               showSigned, showIntAtBase,
               showInt, showOct, showHex,
               readSigned, readSignedDec, readFloating, readInt,
               scanBased, spanExponent,
               readDec, readOct, readHex,
               floatToDigits,
               showEFloat, showFFloat, showGFloat, showFloat,
               readFloat, lexDigits) where

{-#Prelude#-}  -- Indicates definitions of compiler prelude symbols

import PreludeChar ( isDigit, isOctDigit, isHexDigit, isSpace, ord
                   , digitToInt, intToDigit )
import PreludeRatio ( (%), numerator, denominator )
import PreludeArray ( (!), Array, array )

-- This converts a rational to a floating.  This should be used in the
-- Fractional instances of Float and Double.

fromRat :: (RealFloat a) => Rational -> a
fromRat x = 
    if x == 0 then encodeFloat 0 0              -- Handle exceptional cases
    else if x < 0 then - fromRat' (-x)          -- first.
    else fromRat' x

-- Conversion process:
-- Scale the rational number by the RealFloat base until
-- it lies in the range of the mantissa (as used by decodeFloat/encodeFloat).
-- Then round the rational to an Integer and encode it with the exponent
-- that we got from the scaling.
-- To speed up the scaling process we compute the log2 of the number to get
-- a first guess of the exponent.
fromRat' :: (RealFloat a) => Rational -> a
fromRat' x = r
  where b = floatRadix r
        p = floatDigits r
        (minExp0, _) = floatRange r
        minExp = minExp0 - p            -- the real minimum exponent
        xMin = toRational (expt b (p-1))
        xMax = toRational (expt b p)
        p0 = (integerLogBase b (numerator x) -
              integerLogBase b (denominator x) - p) `max` minExp
        f = if p0 < 0 then 1 % expt b (-p0) else expt b p0 % 1
        (x', p') = scaleRat (toRational b) minExp xMin xMax p0 (x / f)
        r = encodeFloat (round x') p'

-- Scale x until xMin <= x < xMax, or p (the exponent) <= minExp.
scaleRat :: Rational -> Int -> Rational -> Rational -> 
             Int -> Rational -> (Rational, Int)
scaleRat b minExp xMin xMax p x =
    if p <= minExp then
        (x, p)
    else if x >= xMax then
        scaleRat b minExp xMin xMax (p+1) (x/b)
    else if x < xMin  then
        scaleRat b minExp xMin xMax (p-1) (x*b)
    else
        (x, p)

-- Exponentiation with a cache for the most common numbers.
minExpt, maxExpt :: Int
minExpt = 0
maxExpt = 1100
expt :: Integer -> Int -> Integer
expt base n =
    if base == 2 && n >= minExpt && n <= maxExpt then
        expts!n
    else
        base^n

expts :: Array Int Integer
expts = array (minExpt,maxExpt) [(n,2^n) | n <- [minExpt .. maxExpt]]

-- Compute the (floor of the) log of i in base b.
-- Simplest way would be just divide i by b until it's smaller then b,
-- but that would be very slow!  We are just slightly more clever.
integerLogBase :: Integer -> Integer -> Int
integerLogBase b i =
     if i < b then
        0
     else
        -- Try squaring the base first to cut down the number of divisions.
        let l = 2 * integerLogBase (b*b) i
            doDiv :: Integer -> Int -> Int
            doDiv i l = if i < b then l else doDiv (i `div` b) (l+1)
        in  doDiv (i `div` (b^l)) l


-- Misc utilities to show integers and floats 

showSigned :: Real a => (a -> ShowS) -> Int -> a -> ShowS
showSigned showPos p x 
  | x < 0     = showParen (p > 6) (showChar '-' . showPos (-x))
  | otherwise = showPos x

-- showInt, showOct, showHex are used for positive numbers only
showInt, showOct, showHex :: Integral a => a -> ShowS
showOct = showIntAtBase  8 intToDigit
showInt = showIntAtBase 10 intToDigit
showHex = showIntAtBase 16 intToDigit

showIntAtBase :: Integral a 
	      => a              -- base
	      -> (Int -> Char)  -- digit to char
	      -> a              -- number to show
	      -> ShowS
showIntAtBase base intToDig n rest
  | base <= 1 = error ("Numeric.showIntAtBase: applied to unsupported base "
                       ++ show (toInteger base))
  | n < 0     = error ("Numeric.showIntAtBase: applied to negative number "
                       ++ show (toInteger n))
  | n' == 0   = rest'
  | otherwise = showIntAtBase base intToDig n' rest'
  where
    (n',d) = quotRem n base
    rest'  = intToDig (fromIntegral d) : rest


readSigned :: (Real a) => ReadS a -> ReadS a
readSigned readPos = readParen False read'
                     where read' r  = read'' r ++
                                      [(-x,t) | ("-",s) <- lex r,
                                                (x,t)   <- read'' s]
                           read'' r = [(n,s)  | (str,s) <- lex r,
                                                (n,"")  <- readPos str]


-- readSignedDec is readSigned readDec (the Read Int and Integer
-- instances) with a fast path for the common case: optional spaces, an
-- optional '-' and a number.  Anything else (parentheses, "- 5") takes
-- readSigned readDec.  (Yale Haskell addition.)  As in base's reader, an
-- 'e' that begins no exponent is not the number's ("15e" is 15, then "e"),
-- and a number with a fraction or an exponent is none.

readSignedDec :: (Integral a) => ReadS a
readSignedDec r =
    case dropWhile isSpace r of
      ('-':s@(c:_)) | isDigit c -> radix negate s
      s@(c:_)       | isDigit c -> radix id s
      _                         -> readSigned readDec r
  where
    -- GHC reads 0x1f, 0o17 and 0b101 too (users guide, "Haskell
    -- standards vs. Glasgow Haskell"); the Report reads only decimal
    radix sign s@('0':x:_) | not (isDigit x) =
      case scanBased s of
        Just (n, t) -> [(sign (fromInteger n), t)]
        Nothing     -> fast sign s
    radix sign s = fast sign s
    -- the digits' value accumulated as they are read (no span: its
    -- pair and the copied digits were most of ioloop's reading)
    fast sign s = decValue sign 0 s
    decValue sign n (d:ds)
      | isDigit d = let n' = n * 10 + fromIntegral (ord d - ord '0')
                    in n' `seq` decValue sign n' ds
    decValue sign n t
      | numberEnds t = [(sign n, t)]
      | otherwise    = []
    numberEnds ('.':c:_) = not (isDigit c)
    numberEnds s         = null (fst (spanExponent s))

-- A number after 0x, 0o or 0b, and the rest.

scanBased :: String -> Maybe (Integer, String)
scanBased ('0':x:s@(d:_))
  | (x == 'x' || x == 'X') && isHexDigit d = based 16 isHexDigit
  | (x == 'o' || x == 'O') && isOctDigit d = based 8 isOctDigit
  | (x == 'b' || x == 'B') && isBin d      = based 2 isBin
  where based b isDig = case span isDig s of (ds, t) -> Just (digitsValue b ds, t)
        isBin c       = c == '0' || c == '1'
scanBased _ = Nothing

digitsValue :: Integer -> String -> Integer
digitsValue b = go 0
  where go n []     = n
        go n (d:ds) = let n' = n * b + fromIntegral (digitToInt d) in n' `seq` go n' ds

-- The exponent that a string begins with (e, a sign, digits), or "", and
-- the rest.

spanExponent :: String -> (String, String)
spanExponent (e:s@(c:t))
  | (e == 'e' || e == 'E') && isDigit c
      = case span isDigit s of (ds, u) -> (e:ds, u)
  | (e == 'e' || e == 'E') && (c == '-' || c == '+')
      = case span isDigit t of
          ([], _) -> ("", e:s)
          (ds, u) -> (e:c:ds, u)
spanExponent s = ("", s)

-- The number that a string beginning with a digit begins with, N times ten
-- to the K, and the rest: (digits of N, N, K, rest).

scanNumber :: String -> (Int, Integer, Integer, String)
scanNumber s = case scanBased s of
  Just (n, t) -> (0, n, 0, t)
  Nothing     -> case span isDigit s of
    (ds, '.':t@(c:_)) | isDigit c ->
      case span isDigit t of (fs, u) -> scaled (ds ++ fs) (toInteger (length fs)) u
    (ds, t) -> scaled ds 0 t
  where
    scaled ds d t = let ds' = dropWhile (== '0') ds
                    in case spanExponent t of
                         (e, u) -> (length ds', digitsValue 10 ds', expValue e - d, u)
    expValue (_:'-':ds) = negate (digitsValue 10 ds)
    expValue (_:'+':ds) = digitsValue 10 ds
    expValue (_:ds)     = digitsValue 10 ds
    expValue []         = 0

scaledRatio :: Integer -> Integer -> Rational
scaledRatio n k | k >= 0    = (n * 10 ^ k) % 1
                | otherwise = n % (10 ^ negate k)

-- The Read Float and Double instances: readSigned over the numbers, NaN and
-- Infinity, with a fast path as readSignedDec's.  A number far out of the
-- type's range is not computed (1e1000000000).

readFloating :: (RealFloat a) => ReadS a
readFloating r =
    case dropWhile isSpace r of
      ('-':s@(c:_)) | isDigit c -> number negate s
      s@(c:_)       | isDigit c -> number id s
      ""                        -> []
      "NaN"                     -> [(0/0, "")]
      "Infinity"                -> [(1/0, "")]
      _                         -> readSigned token r
  where
    number sign s = case scanNumber s of
                      (d, n, k, t) -> [(sign (inRange d n k), t)]
    token "NaN"         = [(0/0, "")]
    token "Infinity"    = [(1/0, "")]
    token s@(c:_) | isDigit c = number id s
    token _             = []
    inRange d n k = x
      where x | n == 0        = 0
              | magnitude > toInteger hi `quot` 3 + 1 = 1/0
              | magnitude < toInteger (lo - floatDigits x) `quot` 3 - 1 = 0
              | otherwise     = fromRational (scaledRatio n k)
            magnitude = k + toInteger d
            (lo, hi)  = floatRange x

-- readInt reads a string of digits using an arbitrary base.  
-- Leading minus signs must be handled elsewhere.

readInt :: (Integral a) => a -> (Char -> Bool) -> (Char -> Int) -> ReadS a
readInt radix isDig digToInt s =
   [(foldl1 (\n d -> n * radix + d) (map (fromIntegral . digToInt) ds), r)
          | (ds,r) <- nonnull isDig s ]

-- Unsigned readers for various bases
readDec, readOct, readHex :: (Integral a) => ReadS a
readDec = readInt 10 isDigit    digitToInt
readOct = readInt  8 isOctDigit digitToInt
readHex = readInt 16 isHexDigit digitToInt


showEFloat     :: (RealFloat a) => Maybe Int -> a -> ShowS
showFFloat     :: (RealFloat a) => Maybe Int -> a -> ShowS
showGFloat     :: (RealFloat a) => Maybe Int -> a -> ShowS
showFloat      :: (RealFloat a) => a -> ShowS

showEFloat d x =  showString (formatRealFloat FFExponent d x)
showFFloat d x =  showString (formatRealFloat FFFixed d x)
showGFloat d x =  showString (formatRealFloat FFGeneric d x)
showFloat      =  showGFloat Nothing 

-- These are the format types.  This type is not exported.

data FFFormat = FFExponent | FFFixed | FFGeneric

formatRealFloat :: (RealFloat a) => FFFormat -> Maybe Int -> a -> String
formatRealFloat fmt decs x 
  = s
  where 
    base = 10
    s = if isNaN x then 
            "NaN"
        else if isInfinite x then 
            if x < 0 then "-Infinity" else "Infinity"
        else if x < 0 || isNegativeZero x then 
            '-' : doFmt fmt (floatToDigits (toInteger base) (-x))
        else 
            doFmt fmt (floatToDigits (toInteger base) x)
    
    doFmt fmt (is, e)
      = let 
           ds = map intToDigit is
        in  
        case fmt of
          FFGeneric -> 
              doFmt (if e < 0 || e > 7 then FFExponent else FFFixed)
                    (is, e)
          FFExponent ->
            case decs of
              Nothing ->
                case ds of
                   []    -> "0.0e0"
                   [d]   -> d : ".0e" ++ show (e-1)
                   d:ds  -> d : '.' : ds ++ 'e':show (e-1)
          
              Just dec | dec <= 0 ->	-- base's: one digit and no point
                case is of
                  [] -> "0e0"
                  _ ->
                    let (ei, is') = roundTo base 1 is
                        d:_ = map intToDigit
                                  (if ei > 0 then init is' else is')
                    in d : 'e' : show (e-1+ei)
              Just dec ->
                let dec' = max dec 1 in
                case is of
                  [] -> '0':'.':take dec' (repeat '0') ++ "e0"
                  _ ->
                    let (ei, is') = roundTo base (dec'+1) is
                        d:ds = map intToDigit
                                   (if ei > 0 then init is' else is')
                    in d:'.':ds  ++ "e" ++ show (e-1+ei)
          
          FFFixed ->
            case decs of
               Nothing 	-- Always prints a decimal point
                 | e > 0     -> take e (ds ++ repeat '0')
                                ++ '.' : mk0 (drop e ds)
                 | otherwise -> "0." ++ mk0 (replicate (-e) '0' ++ ds)
              
               Just dec ->  -- Print decimal point iff dec > 0
                 let dec' = max dec 0 in
                 if e >= 0 then
                   let (ei, is') = roundTo base (dec' + e) is
                       (ls, rs)  = splitAt (e+ei) 
                                              (map intToDigit is')
                   in  mk0 ls ++ mkdot0 rs
                 else
                   let (ei, is') = roundTo base dec' 
                                           (replicate (-e) 0 ++ is)
                       d : ds = map intToDigit 
                                    (if ei > 0 then is' else 0:is')
                   in  d : mkdot0 ds
            where   
              mk0 "" = "0"        -- Print 0.34, not .34
              mk0 s  = s  
    
              mkdot0 "" = ""       -- Print 34, not 34.
              mkdot0 s  = '.' : s  -- when the format specifies no
			           -- digits after the decimal point
    

roundTo :: Int -> Int -> [Int] -> (Int, [Int])
-- (a tie goes to the even digit, as in GHC; the Report's code rounds it up)
roundTo base d is = case f d True is of
                (0, is) -> (0, is)
                (1, is) -> (1, 1 : is)
  where b2 = base `div` 2
        f n _ [] = (0, replicate n 0)
        f 0 e (i:is) | i == b2 && e && all (== 0) is = (0, [])
                     | otherwise = (if i >= b2 then 1 else 0, [])
        f d _ (i:is) = 
            let (c, ds) = f (d-1) (even i) is
                i' = c + i
            in  if i' == base then (1, 0:ds) else (0, i':ds)

--
-- Based on "Printing Floating-Point Numbers Quickly and Accurately"
-- by R.G. Burger and R. K. Dybvig, in PLDI 96.
-- The version here uses a much slower logarithm estimator.  
-- It should be improved.

-- This function returns a non-empty list of digits (Ints in [0..base-1])
-- and an exponent.  In general, if
--      floatToDigits r = ([a, b, ... z], e)
-- then
--      r = 0.ab..z * base^e
-- 

floatToDigits :: (RealFloat a) => Integer -> a -> ([Int], Int)

floatToDigits _ 0 = ([], 0)
floatToDigits base x =
    let (f0, e0) = decodeFloat x
        (minExp0, _) = floatRange x
        p = floatDigits x
        b = floatRadix x
        minExp = minExp0 - p            -- the real minimum exponent

        -- Haskell requires that f be adjusted so denormalized numbers
        -- will have an impossibly low exponent.  Adjust for this.
        f :: Integer
        e :: Int
        (f, e) = let n = minExp - e0
                 in  if n > 0 then (f0 `div` (b^n), e0+n) else (f0, e0)

        (r, s, mUp, mDn) =
           if e >= 0 then
               let be = b^e in
               -- the Report has b for the last component, which gives
               -- digits that are not the shortest (show (2^70 :: Double):
               -- 1.1805916207174114e21 for GHC's ...113e21); GHC's be
               if f == b^(p-1) then
                   (f*be*b*2, 2*b, be*b, be)
               else
                   (f*be*2, 2, be, be)
           else
               if e > minExp && f == b^(p-1) then
                   (f*b*2, b^(-e+1)*2, b, 1)
               else
                   (f*2, b^(-e)*2, 1, 1)
        k = 
            let k0 =
                    if b==2 && base==10 then
                        -- The Report's (p - 1 + e0) * 3 `div` 10 can be
                        -- one too high for x below 1 (2^^(-990) showed as
                        -- 0.9556619453472961e-298), and fixup only raises
                        -- it.  GHC's base uses 8651/28738, just under
                        -- logBase 10 2, which stays low enough (GHC.Float).
                        let lx = p - 1 + e0
                            k1 = (lx * 8651) `quot` 28738
                        in  if lx >= 0 then k1 + 1 else k1
                    else
                        ceiling ((log (fromInteger (f+1)) + 
                                 fromIntegral e * log (fromInteger b)) / 
                                  log (fromInteger base))
                fixup n =
                    if n >= 0 then
                        if r + mUp <= expt base n * s then n else fixup (n+1)
                    else
                        if expt base (-n) * (r + mUp) <= s then n
                                                           else fixup (n+1)
            in  fixup k0

        gen ds rn sN mUpN mDnN =
            let (dn, rn') = (rn * base) `divMod` sN
                mUpN' = mUpN * base
                mDnN' = mDnN * base
            in  case (rn' < mDnN', rn' + mUpN' > sN) of
                (True,  False) -> dn : ds
                (False, True)  -> dn+1 : ds
                (True,  True)  -> if rn' * 2 < sN then dn : ds else dn+1 : ds
                (False, False) -> gen (dn:ds) rn' sN mUpN' mDnN'
        rds =
            if k >= 0 then
                gen [] r (s * expt base k) mUp mDn
            else
                let bk = expt base (-k)
                in  gen [] (r * bk) s (mUp * bk) (mDn * bk)
    in  (map fromIntegral (reverse rds), k)



-- This floating point reader uses a less restrictive syntax for floating
-- point than the Haskell lexer.  The `.' is optional.  (As base's, it skips
-- white space and reads 0x1f, but not NaN and Infinity.)

readFloat     :: (RealFrac a) => ReadS a
readFloat r    = case dropWhile isSpace r of
                   s@(c:_) | isDigit c ->
                     case scanNumber s of
                       (_, n, k, t) -> [(fromRational (scaledRatio n k), t)]
                   _ -> []

lexDigits        :: ReadS String 
lexDigits        =  nonnull isDigit

nonnull          :: (Char -> Bool) -> ReadS String
nonnull p s      =  [(cs,t) | (cs@(_:_),t) <- [span p s]]


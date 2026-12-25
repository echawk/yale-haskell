{-# LANGUAGE TypeFamilies, FlexibleContexts #-}
-- Text.Printf (base 4.17): formatting as C's printf does, with a class of
-- arguments a program may extend.  An argument gives the parser of its
-- length modifiers and its formatter; printf parses each % specification
-- into a FieldFormat for them.
module Text.Printf (
    printf, hPrintf, PrintfArg(..), FieldFormatter, FieldFormat(..),
    FormatAdjustment(..), FormatSign(..), vFmt, ModifierParser,
    FormatParse(..), formatString, formatChar, formatInt, formatInteger,
    formatRealFloat, errorBadFormat, errorShortFormat, errorMissingArgument,
    errorBadArgument, perror, PrintfType, HPrintfType, IsChar(..)
  ) where

import Data.Char
import Data.Int
import Data.List (stripPrefix)
import Data.Word
import Numeric (showEFloat, showFFloat, showGFloat, showFFloatAlt, showGFloatAlt,
                showIntAtBase)
import Numeric.Natural (Natural)
import PreludeModern (errorWithoutStackTrace)
import System.IO
import Data.Text.Rep (Text(Text))
import TextPrims (primTextUnpack)

printf :: PrintfType r => String -> r
printf fmts = spr fmts []

-- | As printf, written to the handle.
hPrintf :: HPrintfType r => Handle -> String -> r
hPrintf hdl fmts = hspr hdl fmts []

-- what printf returns: a String, an IO action, or a function of the next
-- argument (the arguments so far are in reverse)
class PrintfType t where
  spr :: String -> [UPrintf] -> t

class HPrintfType t where
  hspr :: Handle -> String -> [UPrintf] -> t

instance IsChar c => PrintfType [c] where
  spr fmts args = map fromChar (uprintf fmts (reverse args))

instance (a ~ ()) => PrintfType (IO a) where
  spr fmts args = putStr (uprintf fmts (reverse args))

instance (a ~ ()) => HPrintfType (IO a) where
  hspr hdl fmts args = hPutStr hdl (uprintf fmts (reverse args))

instance (PrintfArg a, PrintfType r) => PrintfType (a -> r) where
  spr fmts args = \a -> spr fmts ((parseFormat a, formatArg a) : args)

instance (PrintfArg a, HPrintfType r) => HPrintfType (a -> r) where
  hspr hdl fmts args = \a -> hspr hdl fmts ((parseFormat a, formatArg a) : args)

-- | The types printf formats.
class PrintfArg a where
  formatArg :: a -> FieldFormatter
  parseFormat :: a -> ModifierParser
  parseFormat _ (c : cs) = FormatParse "" c cs
  parseFormat _ "" = errorShortFormat

instance PrintfArg Char where
  formatArg = formatChar
  parseFormat _ cf = parseIntFormat cf
instance IsChar c => PrintfArg [c] where
  formatArg = formatString
instance PrintfArg Int where { formatArg = formatInt; parseFormat _ = parseIntFormat }
instance PrintfArg Int8 where { formatArg = formatInt; parseFormat _ = parseIntFormat }
instance PrintfArg Int16 where { formatArg = formatInt; parseFormat _ = parseIntFormat }
instance PrintfArg Int32 where { formatArg = formatInt; parseFormat _ = parseIntFormat }
instance PrintfArg Int64 where { formatArg = formatInt; parseFormat _ = parseIntFormat }
instance PrintfArg Word where { formatArg = formatInt; parseFormat _ = parseIntFormat }
instance PrintfArg Word8 where { formatArg = formatInt; parseFormat _ = parseIntFormat }
instance PrintfArg Word16 where { formatArg = formatInt; parseFormat _ = parseIntFormat }
instance PrintfArg Word32 where { formatArg = formatInt; parseFormat _ = parseIntFormat }
instance PrintfArg Word64 where { formatArg = formatInt; parseFormat _ = parseIntFormat }
instance PrintfArg Integer where { formatArg = formatInteger; parseFormat _ = parseIntFormat }
instance PrintfArg Natural where
  formatArg = formatInteger . toInteger
  parseFormat _ = parseIntFormat
instance PrintfArg Float where formatArg = formatRealFloat
instance PrintfArg Double where formatArg = formatRealFloat

class IsChar c where
  toChar :: c -> Char
  fromChar :: Char -> c

instance IsChar Char where
  toChar c = c
  fromChar c = c

data FormatAdjustment = LeftAdjust | ZeroPad
data FormatSign = SignPlus | SignSpace

-- | A % specification.
data FieldFormat = FieldFormat {
    fmtWidth :: Maybe Int,
    fmtPrecision :: Maybe Int,
    fmtAdjust :: Maybe FormatAdjustment,
    fmtSign :: Maybe FormatSign,
    fmtAlternate :: Bool,
    fmtModifiers :: String,
    fmtChar :: Char }

-- | A specification's length modifiers and character, and what follows.
data FormatParse = FormatParse {
    fpModifiers :: String, fpChar :: Char, fpRest :: String }

type FieldFormatter = FieldFormat -> ShowS
type ModifierParser = String -> FormatParse
type UPrintf = (ModifierParser, FieldFormatter)

-- | %v as the given character.
vFmt :: Char -> FieldFormat -> FieldFormat
vFmt c ufmt = case fmtChar ufmt of
  'v' -> ufmt { fmtChar = c }
  _ -> ufmt

-- C's length modifiers and the least value of the type each names
intModifiers :: [(String, Integer)]
intModifiers = [
  ("hh", toInteger (minBound :: Int8)),
  ("h", toInteger (minBound :: Int16)),
  ("l", toInteger (minBound :: Int32)),
  ("ll", toInteger (minBound :: Int64)),
  ("L", toInteger (minBound :: Int64)) ]

parseIntFormat :: ModifierParser
parseIntFormat s = case [ (m, r) | m <- ["hh", "h", "ll", "l", "L"], Just r <- [stripPrefix m s] ] of
  (m, c : cs) : _ -> FormatParse m c cs
  (_, "") : _ -> errorShortFormat
  [] -> case s of
    c : cs -> FormatParse "" c cs
    "" -> errorShortFormat

formatChar :: Char -> FieldFormatter
formatChar x ufmt = formatIntegral (Just 0) (toInteger (ord x)) (vFmt 'c' ufmt)

formatString :: IsChar c => [c] -> FieldFormatter
formatString x ufmt = case fmtChar (vFmt 's' ufmt) of
  's' -> (adjust ufmt ("", map toChar (maybe id take (fmtPrecision ufmt) x)) ++)
  c -> errorBadFormat c

formatInt :: (Integral a, Bounded a) => a -> FieldFormatter
formatInt x ufmt =
  let lb = toInteger (minBound `asTypeOf` x)
      ufmt' = if lb == 0 then vFmt 'u' ufmt else ufmt
  in formatIntegral (modifierBound ufmt (Just lb)) (toInteger x) ufmt'

formatInteger :: Integer -> FieldFormatter
formatInteger x ufmt = formatIntegral (modifierBound ufmt Nothing) x ufmt

modifierBound :: FieldFormat -> Maybe Integer -> Maybe Integer
modifierBound ufmt m = case fmtModifiers ufmt of
  "" -> m
  mods -> case lookup mods intModifiers of
    Just b -> Just b
    Nothing -> perror "unknown format modifier"

-- M is the least value of the argument's type, for an unsigned
-- conversion of a negative number
formatIntegral :: Maybe Integer -> Integer -> FieldFormatter
formatIntegral m x ufmt0 = case fmtChar ufmt of
    'd' -> (adjustSigned ufmt (signed prec x) ++)
    'i' -> (adjustSigned ufmt (signed prec x) ++)
    'x' -> (adjust ufmt (unsigned 16 (alt "0x") prec m x) ++)
    'X' -> (adjust ufmt (upper (unsigned 16 (alt "0X") prec m x)) ++)
    'b' -> (adjust ufmt (unsigned 2 (alt "0b") prec m x) ++)
    'o' -> (adjust ufmt (unsigned 8 (alt "0") prec m x) ++)
    'u' -> (adjust ufmt (unsigned 10 Nothing prec m x) ++)
    'c' | x >= 0 && x <= toInteger (ord maxBound) && null (fmtModifiers ufmt),
          Nothing <- prec -> (adjust ufmt ("", [chr (fromInteger x)]) ++)
        | otherwise -> perror "illegal char conversion"
    c -> errorBadFormat c
  where
    prec = fmtPrecision ufmt0
    -- a precision overrides zero padding
    ufmt = vFmt 'd' (case (prec, fmtAdjust ufmt0) of
                       (Just _, Just ZeroPad) -> ufmt0 { fmtAdjust = Nothing }
                       _ -> ufmt0)
    alt s = if x /= 0 && fmtAlternate ufmt then Just s else Nothing
    upper (s1, s2) = (s1, map toUpper s2)

signed :: Maybe Int -> Integer -> (String, String)
signed prec i
  | i < 0 = ("-", digits prec (show (negate i)))
  | otherwise = ("", digits prec (show i))

unsigned :: Integer -> Maybe String -> Maybe Int -> Maybe Integer -> Integer -> (String, String)
unsigned b pre prec m i = case pre of
    Just "0" | '0' : _ <- s -> ("", s)
    Just p -> (p, s)
    Nothing -> ("", s)
  where
    s = digits prec (showIntAtBase b intToDigit value "")
    value | i >= 0 = i
          | Just lb <- m, -2 * lb + i >= 0 = -2 * lb + i
          | otherwise = errorBadArgument

-- at least PREC digits
digits :: Maybe Int -> String -> String
digits Nothing s = s
digits (Just 0) "0" = ""
digits (Just p) s = replicate (p - length s) '0' ++ s

formatRealFloat :: RealFloat a => a -> FieldFormatter
formatRealFloat x ufmt = case fmtChar (vFmt 'g' ufmt) of
  c | c `elem` "eEfFgG" -> (adjustSigned ufmt (real c (fmtPrecision ufmt) (fmtAlternate ufmt) x) ++)
    | otherwise -> errorBadFormat c

real :: RealFloat a => Char -> Maybe Int -> Bool -> a -> (String, String)
real c p a d =
  let shown = case toLower c of
        'e' -> showEFloat p d ""
        'f' -> (if a then showFFloatAlt else showFFloat) p d ""
        _ -> (if a then showGFloatAlt else showGFloat) p d ""
  in case (if isUpper c then map toUpper shown else shown) of
       '-' : cs -> ("-", cs)
       cs -> ("", cs)

-- a sign or prefix and the text, in the field's width
adjust :: FieldFormat -> (String, String) -> String
adjust ufmt (pre, str) = case fmtAdjust ufmt of
    Just LeftAdjust -> pre ++ str ++ fill ' '
    Just ZeroPad -> pre ++ fill '0' ++ str
    Nothing -> fill ' ' ++ pre ++ str
  where fill c = case fmtWidth ufmt of
          Just w -> replicate (w - length pre - length str) c
          Nothing -> ""

adjustSigned :: FieldFormat -> (String, String) -> String
adjustSigned ufmt ("", str) = case fmtSign ufmt of
  Just SignPlus -> adjust ufmt ("+", str)
  Just SignSpace -> adjust ufmt (" ", str)
  Nothing -> adjust ufmt ("", str)
adjustSigned ufmt ps = adjust ufmt ps

uprintf :: String -> [UPrintf] -> String
uprintf s us = uprintfs s us ""

uprintfs :: String -> [UPrintf] -> ShowS
uprintfs "" [] = id
uprintfs "" (_ : _) = errorShortFormat
uprintfs ('%' : '%' : cs) us = showChar '%' . uprintfs cs us
uprintfs ('%' : _) [] = errorMissingArgument
uprintfs ('%' : cs) us = specification False False Nothing False cs us
uprintfs (c : cs) us = showChar c . uprintfs cs us

-- the flags (left, zero, sign, alternate), then width, precision,
-- modifiers and character
specification :: Bool -> Bool -> Maybe FormatSign -> Bool -> String -> [UPrintf] -> ShowS
specification _ z s a ('-' : cs) us = specification True z s a cs us
specification l z _ a ('+' : cs) us = specification l z (Just SignPlus) a cs us
specification l z s a (' ' : cs) us = specification l z s' a cs us
  where s' = case s of { Just SignPlus -> s; _ -> Just SignSpace }
specification l _ s a ('0' : cs) us = specification l True s a cs us
specification l z s _ ('#' : cs) us = specification l z s True cs us
specification l z s a cs0 us0 =
  let (width, cs1, us1) = number cs0 us0
      (prec, cs2, us2) = case cs1 of
        '.' : r -> case number r us1 of
          (Nothing, r', us') -> (Just 0, r', us')
          found -> found
        _ -> (Nothing, cs1, us1)
      left = l || maybe False (< 0) width
  in case us2 of
       [] -> errorMissingArgument
       (parse, format) : us3 ->
         let FormatParse mods c cs3 = parse cs2
         in format (FieldFormat {
              fmtWidth = fmap abs width, fmtPrecision = prec,
              fmtAdjust = if left then Just LeftAdjust else if z then Just ZeroPad else Nothing,
              fmtSign = s, fmtAlternate = a, fmtModifiers = mods, fmtChar = c })
            . uprintfs cs3 us3

-- digits, or * for the next argument
number :: String -> [UPrintf] -> (Maybe Int, String, [UPrintf])
number ('*' : cs) us = case us of
  [] -> errorMissingArgument
  (_, format) : us' ->
    (Just (read (format (FieldFormat Nothing Nothing Nothing Nothing False "" 'd') "")), cs, us')
number cs us = case span isDigit cs of
  ("", _) -> (Nothing, cs, us)
  (ds, r) -> (Just (read ds), r, us)

perror :: String -> a
perror s = errorWithoutStackTrace ("printf: " ++ s)

errorBadFormat :: Char -> a
errorBadFormat c = perror ("bad formatting char " ++ show c)

errorShortFormat, errorMissingArgument, errorBadArgument :: a
errorShortFormat = perror "formatting string ended prematurely"
errorMissingArgument = perror "argument list ended prematurely"
errorBadArgument = perror "bad argument"

-- text's (here, so that programs using Text do not load this module)
instance PrintfArg Text where
  formatArg (Text s) = formatString (primTextUnpack s)

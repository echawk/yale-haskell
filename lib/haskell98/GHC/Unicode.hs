-- GHC.Unicode (base): the character classes and case conversions of
-- Data.Char, and the version of Unicode they follow.
module GHC.Unicode (
    GeneralCategory(..), generalCategory, unicodeVersion,
    isAscii, isLatin1, isControl, isAsciiUpper, isAsciiLower, isPrint,
    isSpace, isUpper, isLower, isAlpha, isDigit, isOctDigit, isHexDigit,
    isAlphaNum, isPunctuation, isSymbol, toUpper, toLower, toTitle
  ) where

import Data.Char
import Data.Version (Version, makeVersion)

-- (base 4.17's)
unicodeVersion :: Version
unicodeVersion = makeVersion [14, 0, 0]

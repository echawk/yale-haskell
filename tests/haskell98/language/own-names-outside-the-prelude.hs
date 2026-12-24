module Main where
abort :: Int
abort = 1
accum :: Int
accum = 1
accumArray :: Int
accumArray = 1
amap :: Int
amap = 1
approxRational :: Int
approxRational = 1
array :: Int
array = 1
assocs :: Int
assocs = 1
bounds :: Int
bounds = 1
chr :: Int
chr = 1
cis :: Int
cis = 1
conjugate :: Int
conjugate = 1
denominator :: Int
denominator = 1
digitToInt :: Int
digitToInt = 1
done :: Int
done = 1
elems :: Int
elems = 1
genericLength :: Int
genericLength = 1
imagPart :: Int
imagPart = 1
inRange :: Int
inRange = 1
index :: Int
index = 1
indices :: Int
indices = 1
intToDigit :: Int
intToDigit = 1
isAlpha :: Int
isAlpha = 1
isAlphaNum :: Int
isAlphaNum = 1
isDigit :: Int
isDigit = 1
isHexDigit :: Int
isHexDigit = 1
isOctDigit :: Int
isOctDigit = 1
ixmap :: Int
ixmap = 1
lexDigits :: Int
lexDigits = 1
lexLitChar :: Int
lexLitChar = 1
listArray :: Int
listArray = 1
magnitude :: Int
magnitude = 1
maxChar :: Int
maxChar = 1
mkPolar :: Int
mkPolar = 1
nub :: Int
nub = 1
numerator :: Int
numerator = 1
nth :: Int
nth = 1
numericEnumFrom :: Int
numericEnumFrom = 1
ord :: Int
ord = 1
partition :: Int
partition = 1
phase :: Int
phase = 1
polar :: Int
polar = 1
products :: Int
products = 1
sums :: Int
sums = 1
range :: Int
range = 1
rangeSize :: Int
rangeSize = 1
readDec :: Int
readDec = 1
readFloat :: Int
readFloat = 1
readHex :: Int
readHex = 1
readInt :: Int
readInt = 1
readLitChar :: Int
readLitChar = 1
readOct :: Int
readOct = 1
readSigned :: Int
readSigned = 1
realPart :: Int
realPart = 1
showEFloat :: Int
showEFloat = 1
showFFloat :: Int
showFFloat = 1
showFloat :: Int
showFloat = 1
showHex :: Int
showHex = 1
showInt :: Int
showInt = 1
showIntAtBase :: Int
showIntAtBase = 1
showLitChar :: Int
showLitChar = 1
showOct :: Int
showOct = 1
showSigned :: Int
showSigned = 1
toLower :: Int
toLower = 1
toUpper :: Int
toUpper = 1
transpose :: Int
transpose = 1
unzip4 :: Int
unzip4 = 1
zip4 :: Int
zip4 = 1
zipWith4 :: Int
zipWith4 = 1
bindIO :: Int
bindIO = 1
thenIO :: Int
thenIO = 1
unIO :: Int
unIO = 1
catch :: Int
catch = 1
match :: Int
match = 1
prec :: Int
prec = 1
os :: Int
os = 1
exit :: Int
exit = 1
(!) :: Int -> Int -> Int
a ! b = a + b
(%) :: Int -> Int -> Int
a % b = a + b
(//) :: Int -> Int -> Int
a // b = a + b
(?) :: Int -> Int -> Int
a ? b = a + b
(\\) :: Int -> Int -> Int
a \\ b = a + b
(=:) :: Int -> Int -> Int
a =: b = a + b
data Array = Array Int deriving (Eq, Show)
data Arrow = Arrow Int deriving (Eq, Show)
data Assoc = Assoc Int deriving (Eq, Show)
data Bin = Bin Int deriving (Eq, Show)
data Box = Box Int deriving (Eq, Show)
data Complex = Complex Int deriving (Eq, Show)
data Dialogue = Dialogue Int deriving (Eq, Show)
data Fail = Fail Int deriving (Eq, Show)
data IOResponse = IOResponse Int deriving (Eq, Show)
data IOResult = IOResult Int deriving (Eq, Show)
data Ix = Ix Int deriving (Eq, Show)
data List = List Int deriving (Eq, Show)
data MkInt = MkInt Int deriving (Eq, Show)
data MkReadPrec = MkReadPrec Int deriving (Eq, Show)
data MkArray = MkArray Int deriving (Eq, Show)
data Nil = Nil Int deriving (Eq, Show)
data STRICT = STRICT Int deriving (Eq, Show)
data StrCont = StrCont Int deriving (Eq, Show)
data Succ = Succ Int deriving (Eq, Show)
data TypeNat = TypeNat Int deriving (Eq, Show)
data Triv = Triv Int deriving (Eq, Show)
data TypeSymbol = TypeSymbol Int deriving (Eq, Show)
data UnitType = UnitType Int deriving (Eq, Show)
data Ratio = Ratio Int deriving (Eq, Show)
data Rational2 = Rational2 Int deriving (Eq, Show)
data IOErrorObj = IOErrorObj Int deriving (Eq, Show)
data P0 = Int :% Int deriving Show
infixl 5 :%
data P1 = Int :+ Int deriving Show
infixl 5 :+
data P2 = Int := Int deriving Show
infixl 5 :=
main :: IO ()
main = do
  print (sum [abort, accum, accumArray, amap, approxRational, array, assocs, bounds, chr, cis, conjugate, denominator, digitToInt, done, elems, genericLength, imagPart, inRange, index, indices, intToDigit, isAlpha, isAlphaNum, isDigit, isHexDigit, isOctDigit, ixmap, lexDigits, lexLitChar, listArray, magnitude, maxChar, mkPolar, nub, numerator, nth, numericEnumFrom, ord, partition, phase, polar, products, sums, range, rangeSize, readDec, readFloat, readHex, readInt, readLitChar, readOct, readSigned, realPart, showEFloat, showFFloat, showFloat, showHex, showInt, showIntAtBase, showLitChar, showOct, showSigned, toLower, toUpper, transpose, unzip4, zip4, zipWith4, bindIO, thenIO, unIO, catch, match, prec, os, exit])
  print (1 ! 2)
  print (1 % 2)
  print (1 // 2)
  print (1 ? 2)
  print (1 \\ 2)
  print (1 =: 2)
  print (Array 1 :: Array)
  print (Arrow 1 :: Arrow)
  print (Assoc 1 :: Assoc)
  print (Bin 1 :: Bin)
  print (Box 1 :: Box)
  print (Complex 1 :: Complex)
  print (Dialogue 1 :: Dialogue)
  print (Fail 1 :: Fail)
  print (IOResponse 1 :: IOResponse)
  print (IOResult 1 :: IOResult)
  print (Ix 1 :: Ix)
  print (List 1 :: List)
  print (MkInt 1 :: MkInt)
  print (MkReadPrec 1 :: MkReadPrec)
  print (MkArray 1 :: MkArray)
  print (Nil 1 :: Nil)
  print (STRICT 1 :: STRICT)
  print (StrCont 1 :: StrCont)
  print (Succ 1 :: Succ)
  print (TypeNat 1 :: TypeNat)
  print (Triv 1 :: Triv)
  print (TypeSymbol 1 :: TypeSymbol)
  print (UnitType 1 :: UnitType)
  print (Ratio 1 :: Ratio)
  print (Rational2 1 :: Rational2)
  print (IOErrorObj 1 :: IOErrorObj)
  print (1 :% 2)
  print (1 :+ 2)
  print (1 := 2)

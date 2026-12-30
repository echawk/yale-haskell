import sys
root = sys.argv[1]

def type_code(t, base, n, signed):
    lo = -(2**(n-1)) if signed else 0
    hi = 2**(n-1)-1 if signed else 2**n-1
    w64 = n == 64
    p = "Word" + str(n) if t == "Word" else t      # in the primitives' names
    # what holds a value: in range, or put in range by W
    def ret(e, wrap):
        return f"{t} ({e})" if w64 or not wrap else f"{t} (primNarrow{p} ({e}))"
    def op2(name, e, wrap=False):
        return f"  {name} = \\ ({t} x) ({t} y) -> " + ret(e, wrap)
    def prim(op, plain):
        return f"prim{op}{p} x y" if w64 else plain
    num = "\n".join([
        op2("(+)", prim("Plus", "x + y"), True),
        op2("(-)", prim("Minus", "x - y"), True),
        op2("(*)", prim("Mul", "x * y"), True)])
    bits = "\n".join([
        op2("(.&.)", prim("And", "x .&. y")),
        op2("(.|.)", prim("Or", "x .|. y")),
        op2("xor", prim("Xor", "xor x y"))])
    if w64:
        shiftl, shiftr = f"primShiftLeft{p} x i", f"primShiftRight{p} x i"
        neg, comp = f"primMinus{p} 0 x", f"primNot{p} x"
        fromi = f"{t} (primIntegerTo{p} i)"
    else:
        shiftl, shiftr = "shiftL x i", "shiftR x i"
        neg, comp = "negate x", "complement x"
        fromi = f"{t} (primNarrow{p} (fromInteger i))"
    unsigned = f"Word{n}"
    if signed:      # by way of the unsigned type's
        rot = (f"{t} (primIntegerToInt64 (primRotateWord64 (primIntegerToWord64 x) i))" if w64
               else f"{t} (primNarrow{p} (primRotate{unsigned} (primNarrow{unsigned} x) i))")
        pop = (f"popCount (primIntegerToWord64 x)" if w64
               else f"popCount (primNarrow{unsigned} x)")
    else:
        rot = f"{t} (primRotateWord{n} x i)"
        pop = "popCount x"
    eqord = f"""
instance Eq {t} where
  {t} x == {t} y = primEq{p} x y
  {t} x /= {t} y = not (primEq{p} x y)

instance Ord {t} where
  {t} x < {t} y  = primLt{p} x y
  {t} x <= {t} y = primLe{p} x y
  {t} x > {t} y  = primLt{p} y x
  {t} x >= {t} y = primLe{p} y x
  compare ({t} x) ({t} y) = if primLt{p} x y then LT else if primEq{p} x y then EQ else GT
""" if w64 else ""
    deriv = "" if w64 else " deriving (Eq, Ord)"
    # as GHC: the one quotient that does not fit
    ovf = f"if y == -1 && x == {lo} then overflow else " if signed else ""
    # unsigned: div is quot, mod is rem
    div, mod = ("div", "mod") if signed else ("quot", "rem")
    if w64:
        toenum = f'''toInteger i >= toInteger (minBound :: {t}) && toInteger i <= toInteger (maxBound :: {t})
                       = fromIntegral i'''
        fromenum = "fromEnum x = fromInteger (toInteger x)" if signed else f'''-- (GHC's Int is as wide as a Word64: past its bounds, an error; ours may be
  -- narrower, and a value between the two wraps, as fromIntegral has it)
  fromEnum x | x > maxBound `quot` 2 = fromEnumError "{t}" x
             | otherwise = fromInteger (toInteger x)'''
        fromto = f'''enumFromTo x y = map fromInteger [toInteger x .. toInteger y]
  enumFromThenTo x y z = map fromInteger [toInteger x, toInteger y .. toInteger z]'''
        unsafe = "(a, _) i = fromInteger (toInteger i - toInteger a)"
    else:
        toenum = f"i >= {lo} && i <= {hi} = {t} i"
        fromenum = f"fromEnum ({t} x) = x"
        fromto = f'''enumFromTo ({t} x) ({t} y) = map {t} [x .. y]
  enumFromThenTo ({t} x) ({t} y) ({t} z) = map {t} [x, y .. z]'''
        unsafe = f"({t} a, _) ({t} i) = i - a"
    return f"""
-- {t}: {'signed' if signed else 'unsigned'} {n}-bit integers, kept in range in an {base}
newtype {t} = {t} {base}{deriv}
{eqord}
instance Show {t} where
  showsPrec p ({t} x) = showsPrec p x

instance Read {t} where
  readsPrec p s = [(fromInteger i, r) | (i, r) <- readsPrec p s]

instance Bounded {t} where
  minBound = {t} ({lo})
  maxBound = {t} {hi}

instance Num {t} where
{num}
  negate ({t} x) = {ret(neg, True)}
  abs{" (" + t + " x) = " + ret("if x < 0 then " + neg + " else x", True) if signed else " x = x"}
  signum ({t} x) = {t} (signum x)
  fromInteger i = {fromi}

instance Real {t} where
  toRational x = toRational (toInteger x)

instance Enum {t} where
  succ x | x == maxBound = succError "{t}"
         | otherwise     = x + 1
  pred x | x == minBound = predError "{t}"
         | otherwise     = x - 1
  toEnum i | {toenum}
           | otherwise = toEnumError "{t}" i (minBound :: {t}, maxBound)
  {fromenum}
  enumFrom x = enumFromTo x maxBound
  enumFromThen x y = enumFromThenTo x y (if y >= x then maxBound else minBound)
  {fromto}

instance Integral {t} where
  quot ({t} x) ({t} y) = {ovf}{t} (quot x y)
  rem ({t} x) ({t} y)  = {t} (rem x y)
  div ({t} x) ({t} y)  = {ovf}{t} ({div} x y)
  mod ({t} x) ({t} y)  = {t} ({mod} x y)
  quotRem x y = let r = rem x y in r `seq` (quot x y, r)
  divMod x y  = let r = mod x y in r `seq` (div x y, r)
  toInteger ({t} x) = toInteger x

instance Ix {t} where
  range (a, b)     = [a .. b]
  index b i | inRange b i = unsafeIndex b i
            | otherwise   = hopelessIndexError
  unsafeIndex {unsafe}
  inRange (a, b) i = a <= i && i <= b

instance Bits {t} where
{bits}
  complement ({t} x) = {ret(comp, not signed)}
  shift x i | i >= 0    = shiftL x i
            | otherwise = shiftR x (negate i)
  shiftL ({t} x) i = {ret(shiftl, True)}
  shiftR ({t} x) i = {t} ({shiftr})
  rotate ({t} x) i = {rot}
  testBit ({t} x) i = i < {n} && testBit x i
  bitSize _    = {n}
  isSigned _   = {'True' if signed else 'False'}
  popCount ({t} x) = {pop}
"""

def finite(types):
    return "\n" + "".join(f"instance FiniteBits {t[0]} where finiteBitSize = bitSize\n" for t in types)

OVERFLOW = """import BasePrims (primThrowExc, primMakeArithError)

-- base's ArithException Overflow
overflow :: a
overflow = primThrowExc (primMakeArithError 0)
"""

WORD_SWAPS = """
byteSwap16 :: Word16 -> Word16
byteSwap16 w = (w `shiftL` 8) .|. (w `shiftR` 8)

byteSwap32 :: Word32 -> Word32
byteSwap32 w = (w `shiftL` 24) .|. ((w .&. 0xff00) `shiftL` 8)
               .|. ((w `shiftR` 8) .&. 0xff00) .|. (w `shiftR` 24)

byteSwap64 :: Word64 -> Word64
byteSwap64 w = foldl (\\ acc i -> (acc `shiftL` 8) .|. ((w `shiftR` (8 * i)) .&. 0xff)) 0 [0 .. 7]

-- the bits in the opposite order
bitReverse8 :: Word8 -> Word8
bitReverse8 = reversed 8

bitReverse16 :: Word16 -> Word16
bitReverse16 = reversed 16

bitReverse32 :: Word32 -> Word32
bitReverse32 = reversed 32

bitReverse64 :: Word64 -> Word64
bitReverse64 = reversed 64

reversed :: (Num a, Bits a) => Int -> a -> a
reversed n w = foldl (\\ acc i -> (acc `shiftL` 1) .|. ((w `shiftR` i) .&. 1)) 0 [0 .. n - 1]
"""

def module(name, exports, types, doc, overflow="", tail=""):
    body = "".join(type_code(*ty) for ty in types)
    return f"""-- {name}: the Haskell 2010 library module (Report 2010), for Yale
-- Haskell's Haskell 98 dialect.  {doc}
-- Generated by tools/gen/gen-intword.py; edit that, not this file.
module {name} ({exports}) where

import GHC.Enum (succError, predError, toEnumError, fromEnumError)
import PreludeCore (Ix(range, index, inRange, rangeSize, unsafeIndex), hopelessIndexError)
import Data.Bits
import BitsPrims
{overflow}{body}{finite(types)}{tail}"""

ints = [("Int8","Int",8,True),("Int16","Int",16,True),("Int32","Int",32,True),("Int64","Integer",64,True)]
words = [("Word8","Int",8,False),("Word16","Int",16,False),("Word32","Int",32,False),
         ("Word64","Integer",64,False),("Word","Integer",64,False)]
open(f"{root}/Data/Int.hs","w").write(module("Data.Int", "Int, Int8, Int16, Int32, Int64", ints,
  "Each type is a newtype\n-- over Int (Int64 over Integer, since Int is a 63-bit fixnum) holding the\n-- value in range, so arithmetic wraps (Data/BitsPrims.hi's primitives).", OVERFLOW))
open(f"{root}/Data/Word.hs","w").write(module("Data.Word", "Word, Word8, Word16, Word32, Word64, byteSwap16, byteSwap32, byteSwap64,\n                  bitReverse8, bitReverse16, bitReverse32, bitReverse64", words,
  "Each type is a newtype\n-- over Int (Word64 and Word over Integer) holding the value reduced\n-- modulo 2^n, so arithmetic wraps.  Word is 64 bits, as in GHC.", tail=WORD_SWAPS))

-- binary 0.8.9.1 (BSD licence, Data/LICENSE.binary), for Yale Haskell: GHC 9.4's branches of its CPP.
{-# LANGUAGE FlexibleContexts #-}

-- | This module was written based on
--   <http://hackage.haskell.org/package/reinterpret-cast-0.1.0/docs/src/Data-ReinterpretCast-Internal-ImplArray.html>.
--
--   Implements casting via a 1-element STUArray, as described in
--   <http://stackoverflow.com/a/7002812/263061>.
module Data.Binary.FloatCast
  ( floatToWord  -- | Reinterpret-casts a `Float` to a `Word32`.
  , wordToFloat  -- | Reinterpret-casts a `Word32` to a `Float`.
  , doubleToWord -- | Reinterpret-casts a `Double` to a `Word64`.
  , wordToDouble -- | Reinterpret-casts a `Word64` to a `Double`.

  ) where


import Data.Word (Word32, Word64)
import GHC.Float (castWord32ToFloat, castFloatToWord32, castWord64ToDouble, castDoubleToWord64)

floatToWord :: Float -> Word32
floatToWord = castFloatToWord32
{-# INLINE floatToWord #-}

wordToFloat :: Word32 -> Float
wordToFloat = castWord32ToFloat
{-# INLINE wordToFloat #-}

doubleToWord :: Double -> Word64
doubleToWord = castDoubleToWord64
{-# INLINE doubleToWord #-}

wordToDouble :: Word64 -> Double
wordToDouble = castWord64ToDouble
{-# INLINE wordToDouble #-}


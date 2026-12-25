-- GHC.Float.RealFracMethods (base): RealFrac's methods, one name for each
-- type.
module GHC.Float.RealFracMethods (
    ceilingDoubleInt, ceilingDoubleInteger, floorDoubleInt,
    floorDoubleInteger, roundDoubleInt, roundDoubleInteger,
    truncateDoubleInteger, properFractionDoubleInt, properFractionDoubleInteger,
    ceilingFloatInt, ceilingFloatInteger, floorFloatInt,
    floorFloatInteger, roundFloatInt, roundFloatInteger,
    truncateFloatInteger, properFractionFloatInt, properFractionFloatInteger,
    double2Int, int2Double, float2Int, int2Float
  ) where

import GHC.Float (double2Int, int2Double, float2Int, int2Float)

ceilingDoubleInt :: Double -> Int
ceilingDoubleInt = ceiling

ceilingDoubleInteger :: Double -> Integer
ceilingDoubleInteger = ceiling

floorDoubleInt :: Double -> Int
floorDoubleInt = floor

floorDoubleInteger :: Double -> Integer
floorDoubleInteger = floor

roundDoubleInt :: Double -> Int
roundDoubleInt = round

roundDoubleInteger :: Double -> Integer
roundDoubleInteger = round

truncateDoubleInteger :: Double -> Integer
truncateDoubleInteger = truncate

properFractionDoubleInt :: Double -> (Int, Double)
properFractionDoubleInt = properFraction

properFractionDoubleInteger :: Double -> (Integer, Double)
properFractionDoubleInteger = properFraction

ceilingFloatInt :: Float -> Int
ceilingFloatInt = ceiling

ceilingFloatInteger :: Float -> Integer
ceilingFloatInteger = ceiling

floorFloatInt :: Float -> Int
floorFloatInt = floor

floorFloatInteger :: Float -> Integer
floorFloatInteger = floor

roundFloatInt :: Float -> Int
roundFloatInt = round

roundFloatInteger :: Float -> Integer
roundFloatInteger = round

truncateFloatInteger :: Float -> Integer
truncateFloatInteger = truncate

properFractionFloatInt :: Float -> (Int, Float)
properFractionFloatInt = properFraction

properFractionFloatInteger :: Float -> (Integer, Float)
properFractionFloatInteger = properFraction

{-# LANGUAGE MagicHash, UnboxedTuples #-}
-- GHC.Num (base): the class Num, and the modules of Integer and Natural
-- arithmetic under its primitive names.
module GHC.Num (Num((+), (-), (*), negate, abs, signum, fromInteger),
                subtract, quotRemInteger, module GHC.Num.Integer,
                module GHC.Num.Natural) where

import GHC.Num.Integer
import GHC.Num.Natural

quotRemInteger :: Integer -> Integer -> (# Integer, Integer #)
quotRemInteger = integerQuotRem#

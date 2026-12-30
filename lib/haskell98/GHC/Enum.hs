-- GHC.Enum (base): Enum and Bounded.
module GHC.Enum (
    Bounded(..), Enum(..), boundedEnumFrom, boundedEnumFromThen, succError,
    predError, toEnumError, fromEnumError
  ) where



boundedEnumFrom :: (Enum a, Bounded a) => a -> [a]
boundedEnumFrom n = map toEnum [fromEnum n .. fromEnum (maxBound `asTypeOf` n)]

boundedEnumFromThen :: (Enum a, Bounded a) => a -> a -> [a]
boundedEnumFromThen n1 n2
  | i2 >= i1 = map toEnum [i1, i2 .. fromEnum (maxBound `asTypeOf` n1)]
  | otherwise = map toEnum [i1, i2 .. fromEnum (minBound `asTypeOf` n1)]
  where i1 = fromEnum n1
        i2 = fromEnum n2

succError, predError :: String -> a
succError t = error ("Enum.succ{" ++ t ++ "}: tried to take `succ' of maxBound")
predError t = error ("Enum.pred{" ++ t ++ "}: tried to take `pred' of minBound")

fromEnumError :: Show a => String -> a -> b
fromEnumError t x = error
  ("Enum.fromEnum{" ++ t ++ "}: value (" ++ show x ++ ") is outside of Int's bounds "
   ++ show (minBound :: Int, maxBound :: Int))

toEnumError :: Show a => String -> Int -> (a, a) -> b
toEnumError t i bnds = error
  ("Enum.toEnum{" ++ t ++ "}: tag (" ++ show i ++ ") is outside of bounds " ++ show bnds)

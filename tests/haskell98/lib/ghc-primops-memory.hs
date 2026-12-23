{-# LANGUAGE MagicHash, UnboxedTuples #-}
-- GHC.Exts' arrays of characters and of sized integers, unaligned access,
-- compare-and-swap, and exact carries (GHC's primops/should_run).
module Main where

import GHC.Exts
import GHC.Word

chars :: String
chars = case newByteArray# 16# realWorld# of
  (# s0, a #) -> case writeCharArray# a 0# 'z'# s0 of
    s1 -> case writeCharArray# a 1# 'q'# s1 of
      s2 -> case writeWideCharArray# a 1# 'w'# s2 of
        s3 -> case readCharArray# a 0# s3 of
          (# s4, c #) -> case readCharArray# a 1# s4 of
            (# s5, d #) -> case readWideCharArray# a 1# s5 of
              (# _, e #) -> [C# c, C# d, C# e]

unaligned :: (Int, Word)
unaligned = case newByteArray# 24# realWorld# of
  (# s0, a #) -> case setByteArray# a 0# 24# 0# s0 of
    s1 -> case writeWord8ArrayAsInt# a 3# 1234567# s1 of
      s2 -> case readWord8ArrayAsInt# a 3# s2 of
        (# s3, n #) -> case readWord8Array# a 3# s3 of
          (# _, w #) -> (I# n, W# (word8ToWord# w))

cas :: (Int, Int, Int)
cas = case newByteArray# 16# realWorld# of
  (# s0, a #) -> case writeIntArray# a 0# 5# s0 of
    s1 -> case casIntArray# a 0# 5# 9# s1 of
      (# s2, old #) -> case casIntArray# a 0# 5# 7# s2 of
        (# s3, old2 #) -> case readIntArray# a 0# s3 of
          (# _, now #) -> (I# old, I# old2, I# now)

main :: IO ()
main = do
  print chars
  print unaligned
  print cas
  print (map (\w -> (bitReverse8 w, byteSwap16 (fromIntegral w))) [1, 2, 0x81])
  print (bitReverse16 1, bitReverse32 1, bitReverse64 1)

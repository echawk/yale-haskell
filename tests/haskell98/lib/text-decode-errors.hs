-- What decoding bytes that are not UTF-8 says, and what is put for them.
module Main where

import Control.Exception
import qualified Data.ByteString as B
import qualified Data.ByteString.Lazy as L
import qualified Data.Text as T
import qualified Data.Text.Encoding as E
import qualified Data.Text.Encoding.Error as E
import qualified Data.Text.Lazy as TL
import qualified Data.Text.Lazy.Encoding as LE
import Data.Word (Word8)

cases :: [[Word8]]
cases = [ [97, 233, 99, 100], [97, 0xE2, 0x82, 99], [0xE2, 0x82], [0xE2], [0x80, 97]
        , [0xC0, 0x80], [0xED, 0xA0, 0x80, 97], [0xF0, 0x9F, 0x98, 97]
        , [0xF0, 0x9F, 0x98, 0x80, 0xFF], [0xF5, 97], [0xE2, 0xE2, 0x82, 0xAC]
        , [0xF0, 0x80, 0x80, 0x80], [0xE0, 0x80, 97], [0xF4, 0x90, 0x80, 0x80] ]

main :: IO ()
main = mapM_ one cases
  where
    one c = do
      let bs = B.pack c
          tried :: String -> IO ()
          tried s = do
            r <- try (evaluate (length s))
            print (r :: Either E.UnicodeException Int)
      print c
      tried (T.unpack (E.decodeUtf8With E.strictDecode bs))
      tried (TL.unpack (LE.decodeUtf8 (L.fromStrict bs)))
      print (E.decodeUtf8With E.lenientDecode bs, E.decodeUtf8With E.ignore bs)

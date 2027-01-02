-- Data.Binary.Get fed by pieces, with its errors and where they are.
import Data.Binary
import Data.Binary.Get
import Data.Binary.Put
import Control.Applicative
import Control.Monad
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import qualified Data.ByteString.Lazy as L
import qualified Data.ByteString.Lazy.Char8 as LC

data P = P Word16 B.ByteString deriving Show

p :: Get P
p = do
  n <- label "length" getWord16be
  when (n == 0) $ fail "empty"
  P n <$> label "body" (getByteString (fromIntegral n))

feed :: Show a => Decoder a -> [B.ByteString] -> String
feed (Done rest off x) bs = "done " ++ show (rest : bs) ++ " " ++ show off ++ " " ++ show x
feed (Fail rest off e) _ = "fail " ++ show rest ++ " " ++ show off ++ " " ++ show e
feed (Partial k) (b : bs) = feed (k (Just b)) bs
feed (Partial k) [] = feed (k Nothing) []

either3 :: Show a => Either (L.ByteString, ByteOffset, String) (L.ByteString, ByteOffset, a) -> String
either3 (Left (r, o, e)) = "left " ++ show (L.unpack r, o, e)
either3 (Right (r, o, x)) = "right " ++ show (L.unpack r, o, x)

main :: IO ()
main = do
  let bytes = B.pack [0, 5] <> C.pack "hello" <> C.pack "rest"
  putStrLn (feed (runGetIncremental p) [bytes])
  putStrLn (feed (runGetIncremental p) (map B.singleton (B.unpack bytes)))
  putStrLn (feed (runGetIncremental p) [B.take 4 bytes])
  putStrLn (feed (runGetIncremental p) [B.pack [0], B.pack [0, 1, 2]])
  print (case pushEndOfInput (pushChunks (runGetIncremental p) (L.fromChunks [B.take 1 bytes, B.drop 1 bytes])) of
           Done r o x -> (r, o, show x); _ -> error "no")
  let l = L.fromChunks [B.pack [1, 2, 3], B.pack [4, 5, 6, 7], B.pack [8, 9]]
      go :: Show a => Get a -> IO ()
      go g = putStrLn (either3 (runGetOrFail g l))
  go (getWord32be >> bytesRead)
  go ((,) <$> lookAhead getWord32le <*> getWord32le)
  go (lookAheadM (getWord8 >> return (Nothing :: Maybe ())) >> getWord8)
  go (lookAheadM (Just <$> getWord8) >> getWord8)
  go (lookAheadE (getWord8 >> return (Left 'x' :: Either Char ())) >> getWord8)
  go (isolate 5 (getWord16be >> getByteString 3))
  go (isolate 5 getWord16be)
  go (isolate 20 (getByteString 9))
  go (isolate (-1) getWord8)
  go ((getWord64be >> getWord64be) <|> getWord64le)
  go (getWord8 >> (mzero :: Get ()) <|> fail "second")
  go (many getWord16host >>= \xs -> return (length xs))
  go (some (getWord8 >>= \w -> guard (w < 5) >> return w))
  go (skip 4 >> isEmpty)
  go (skip 9 >> isEmpty)
  go (skip 10)
  go (L.unpack <$> getLazyByteString 5)
  go (B.unpack <$> getRemainingB)
  go (getLazyByteStringNul)
  go (label "outer" (label "inner" (skip 2 >> fail "here")) :: Get ())
  print (runGet getLazyByteStringNul (LC.pack "abc\0def"))
  print (runGet (replicateM 3 getInt8) (L.pack [255, 0, 128]))
  print (runGet ((,,) <$> getFloatbe <*> getDoublele <*> getInt16be)
           (runPut (putFloatbe 1.5 >> putDoublele (-0.1) >> putInt16be (-2))))
  print (runGet ((,,,) <$> getInt32le <*> getInt64be <*> getFloathost <*> getWordhost)
           (runPut (putInt32le (-7) >> putInt64be minBound >> putFloathost 3.25 >> putWordhost 77)))
  where getRemainingB = L.toStrict <$> getRemainingLazyByteString

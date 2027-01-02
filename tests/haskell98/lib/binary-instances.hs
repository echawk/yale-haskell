{-# LANGUAGE DeriveGeneric, DeriveAnyClass #-}
-- The bytes of the Binary instances, and back.
import Data.Binary
import Data.Binary.Put
import GHC.Generics (Generic)
import Data.Int
import Data.Char (ord)
import Data.Complex
import Data.Fixed
import Data.Functor.Identity
import Data.List.NonEmpty (NonEmpty(..))
import qualified Data.Monoid as M
import Data.Ratio
import qualified Data.Semigroup as S
import Data.Version
import Data.Void
import Data.Array
import Data.Array.Unboxed (UArray)
import qualified Data.Array.Unboxed as U
import qualified Data.ByteString.Char8 as C
import qualified Data.ByteString.Lazy as L
import qualified Data.ByteString.Lazy.Char8 as LC
import qualified Data.ByteString.Short as S (ShortByteString, toShort)
import qualified Data.IntMap as IM
import qualified Data.IntSet as IS
import qualified Data.Map as Map
import qualified Data.Sequence as Seq
import qualified Data.Set as Set
import qualified Data.Text as T
import qualified Data.Text.Lazy as TL
import qualified Data.Tree as Tr
import Numeric.Natural

t :: (Binary a, Show a, Eq a) => a -> IO ()
t x = do
  let b = encode x
  putStrLn (show x ++ " " ++ show (L.unpack b) ++ (if decode b == x then "" else " WRONG " ++ show (decode b `asTypeOf` x)))

data Op = Add | Sub | Neg deriving (Show, Eq, Generic, Binary)
data E = Lit { val :: Int, tag :: Maybe Bool } | Bin Op E E | U () deriving (Show, Eq, Generic)
instance Binary E
newtype W a = W [a] deriving (Show, Eq, Generic)
instance Binary a => Binary (W a)

main :: IO ()
main = do
  t (); t True; t LT; t 'a'; t 'λ'; t '\1114111'; t "aλ"
  t (1 :: Word8); t (258 :: Word16); t (-2 :: Int32); t (2 ^ 40 :: Int64); t (-1 :: Int); t (maxBound :: Word32)
  t (0 :: Integer); t (-5 :: Integer); t (2 ^ 31 :: Integer); t (-(2 ^ 100) :: Integer); t (2 ^ 70 :: Natural); t (3 :: Natural)
  t (1.5 :: Double); t (-0.1 :: Float); t (3 % 4 :: Rational); t (1.25 :: Centi); t (1 :+ 2 :: Complex Double)
  t (1 :: Int, 'x', True); t (Just 'q'); t (Left 1 :: Either Word8 Char); t [1, 2 :: Word8]
  t (Identity 'a'); t (1 :| [2, 3 :: Word16]); t (M.Sum (3 :: Int8)); t (M.First (Just 'a')); t (M.All True); t (M.Dual "x")
  t (S.Min 'a'); t (S.Arg 'a' 'b'); t (makeVersion [1, 2])
  t (Map.fromList [(1 :: Word8, 'a'), (2, 'b')]); t (Set.fromList "hello"); t (IM.fromList [(5, 'x')]); t (IS.fromList [3, 1])
  t (Seq.fromList "ab"); t (Tr.Node 'a' [Tr.Node 'b' []])
  t (listArray (0, 2) "abc" :: Array Word8 Char); t (U.listArray (1, 2) [7, 8] :: UArray Word8 Word16)
  t (C.pack "bytes"); t (LC.pack "lazy"); t (S.toShort (C.pack "short")); t (T.pack "té"); t (TL.pack "→")
  t Neg; t (Bin Add (Lit 1 (Just True)) (U ())); t (W [Add, Sub])
  print (L.length (encode [1 .. 3000 :: Int]), sum (decode (encode [1 .. 3000 :: Int]) :: [Int]))
  print (L.unpack (runPut (putByteString (C.pack "ab") <> putCharUtf8 'é' <> putStringUtf8 "xyz" <> putWord24 1)))
  where putWord24 w = mapM_ putWord8 [0, 0, w]

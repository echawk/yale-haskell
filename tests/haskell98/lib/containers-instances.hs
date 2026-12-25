{-# LANGUAGE OverloadedLists, TemplateHaskell, DeriveDataTypeable #-}
-- the instances of IsList, Data, Lift, Generic and NFData for containers',
-- text's and bytestring's types
import Control.DeepSeq
import Data.Data
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as BC
import qualified Data.ByteString.Lazy as BL
import qualified Data.ByteString.Short as SB
import qualified Data.IntMap as IM
import qualified Data.IntSet as IS
import qualified Data.Map as M
import qualified Data.Sequence as Seq
import qualified Data.Set as S
import qualified Data.Text as T
import qualified Data.Text.Lazy as TL
import Data.Array
import Data.Functor.Compose
import Data.Graph (SCC(..))
import Data.Tree
import Data.Version
import qualified GHC.Exts as E
import GHC.Generics (from, datatypeName, Generic)
import Language.Haskell.TH.Syntax (lift)

data Doc = Doc { title :: T.Text, meta :: M.Map String Int, tags :: S.Set Char, body :: [Doc] }
  deriving (Show, Eq, Data)

-- every Int in a value increased
bump :: Data a => a -> a
bump = gmapT bump `ext` (+ (1 :: Int))
  where ext :: (Typeable a, Typeable b) => (a -> a) -> (b -> b) -> a -> a
        ext d f = maybe d id (cast f)

main :: IO ()
main = do
  print ([(2, 'b'), (1, 'a')] :: M.Map Int Char, [3, 1, 3] :: S.Set Int, [(5, "x")] :: IM.IntMap String, [2, 1] :: IS.IntSet)
  print (['h', 'i'] :: T.Text, ['l', 'z'] :: TL.Text, [104, 105] :: B.ByteString, [108] :: BL.ByteString, [115] :: SB.ShortByteString, [1, 2] :: Seq.Seq Int)
  print (E.toList (T.pack "xy"), E.toList (M.fromList [('k', 1 :: Int)]), showVersion [1, 2, 3])
  let d = Doc (T.pack "one") [("n", 1)] ['a', 'b'] [Doc (T.pack "two") [] [] []]
  print (bump d)
  print (toConstr (meta d), constrFields (toConstr d), dataTypeOf (title d), toConstr (title d), gmapQ (show . toConstr) d)
  print (fromConstrB (fromConstr (toConstr (7 :: Int))) (toConstr (Just (1 :: Int))) :: Maybe Int)
  print (toConstr (Node 'a' []), datatypeName (from (Node 'a' [])))
  print $(lift (M.fromList [(1 :: Int, "one")]))
  print ($(lift (S.fromList "hello")), $(lift (IM.fromList [(1, True)])), $(lift (IS.fromList [4, 3])), $(lift (Seq.fromList [1.5 :: Double])))
  print ($(lift (Node 'r' [Node 's' []])), $(lift (SB.toShort (BC.pack "sh"))))
  print (rnf (listArray (0, 1) [M.fromList [(1 :: Int, 'a')], M.empty] :: Array Int (M.Map Int Char)), rnf (Compose (Just (Just 'a'))), rnf (typeOf 'a'))

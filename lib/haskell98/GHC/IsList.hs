{-# LANGUAGE TypeFamilies #-}
-- GHC.IsList (base): OverloadedLists' class (parser/exp-parser.mumble).
-- Item is an associated type family, as in base.  The instances for
-- containers', text's and bytestring's types are in those modules.
module GHC.IsList (IsList(..), Item) where

import qualified Data.List.NonEmpty as NE
import PreludeModern (CallStack(..), SrcLoc)
import Control.Applicative (ZipList(..))

class IsList l where
  type Item l
  fromList :: [Item l] -> l
  toList :: l -> [Item l]
  fromListN :: Int -> [Item l] -> l
  fromListN _ = fromList

instance IsList [a] where
  type Item [a] = a
  fromList xs = xs
  toList xs = xs

instance IsList (NE.NonEmpty a) where
  type Item (NE.NonEmpty a) = a
  fromList = NE.fromList
  toList = NE.toList

-- text's and bytestring's (ListLike's instances use them)

instance IsList (ZipList a) where
  type Item (ZipList a) = a
  fromList = ZipList
  toList = getZipList

instance IsList CallStack where
  type Item CallStack = (String, SrcLoc)
  fromList = foldr (\(f, l) s -> PushCallStack f l s) EmptyCallStack
  toList EmptyCallStack = []
  toList (PushCallStack f l s) = (f, l) : toList s
  toList (FreezeCallStack s) = toList s

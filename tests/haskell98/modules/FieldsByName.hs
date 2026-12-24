{-# LANGUAGE DuplicateRecordFields #-}
module FieldsByName (V(MkV, x), W(..), px) where
data V = MkV { x :: Int, y :: Bool } deriving Show
data W = MkW { x :: Char, z :: Int } deriving Show
data P = P { px :: Int }

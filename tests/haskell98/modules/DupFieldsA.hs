{-# LANGUAGE DuplicateRecordFields #-}
module DupFieldsA where
data P = P { name :: String, age :: Int } deriving Show
data S = S { name :: Int, tag :: Bool } deriving Show

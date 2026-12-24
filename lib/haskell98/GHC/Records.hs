-- GHC.Records (base): the HasField class.  HasField "f" (T a) b is solved
-- for each field f of T, as GHC does (type/mp-classes.mumble), beside the
-- instances a program writes; OverloadedRecordDot's e.f is getField @"f" e.
{-# LANGUAGE FunctionalDependencies, KindSignatures, PolyKinds #-}
module GHC.Records (HasField(getField)) where

class HasField x r a | x r -> a where
  getField :: r -> a

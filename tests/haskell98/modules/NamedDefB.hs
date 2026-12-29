{-# LANGUAGE NamedDefaults #-}
module NamedDefB (default Pick) where
-- a shorter list of the same class, and one that is not exported
import NamedDefA (Pick)
default Pick (Int)
default Show (Integer)

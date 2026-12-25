-- GHC.ByteOrder (base).  Memory (Foreign) is the host's, little-endian on
-- every platform the runtime is used on.
module GHC.ByteOrder (ByteOrder(..), targetByteOrder) where

data ByteOrder = BigEndian | LittleEndian
  deriving (Eq, Ord, Bounded, Enum, Read, Show)

targetByteOrder :: ByteOrder
targetByteOrder = LittleEndian

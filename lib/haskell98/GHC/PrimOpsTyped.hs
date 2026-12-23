{-# LANGUAGE MagicHash #-}
-- GHC.PrimOpsTyped: the primops of GHC.PrimOps whose types have Word,
-- at that type (an interface cannot name Data.Word's Word; the
-- primitives are declared there at any type, yale_NAME).
module GHC.PrimOpsTyped (
    indexWordArray#, readWordArray#, writeWordArray#, indexWordOffAddr#, readWordOffAddr#, writeWordOffAddr#, primSetWordArray#, primSetWordOffAddr#, indexWord8Array#, readWord8Array#, writeWord8Array#, indexWord8OffAddr#, readWord8OffAddr#, writeWord8OffAddr#, primSetWord8Array#, primSetWord8OffAddr#, indexWord16Array#, readWord16Array#, writeWord16Array#, indexWord16OffAddr#, readWord16OffAddr#, writeWord16OffAddr#, primSetWord16Array#, primSetWord16OffAddr#, indexWord32Array#, readWord32Array#, writeWord32Array#, indexWord32OffAddr#, readWord32OffAddr#, writeWord32OffAddr#, primSetWord32Array#, primSetWord32OffAddr#, indexWord64Array#, readWord64Array#, writeWord64Array#, indexWord64OffAddr#, readWord64OffAddr#, writeWord64OffAddr#, primSetWord64Array#, primSetWord64OffAddr#,
    indexWord8ArrayAsWord#, readWord8ArrayAsWord#, writeWord8ArrayAsWord#,
    indexWord8OffAddrAsWord#, readWord8OffAddrAsWord#,
    writeWord8OffAddrAsWord#, indexWord8ArrayAsWord16#,
    readWord8ArrayAsWord16#, writeWord8ArrayAsWord16#,
    indexWord8OffAddrAsWord16#, readWord8OffAddrAsWord16#,
    writeWord8OffAddrAsWord16#, indexWord8ArrayAsWord32#,
    readWord8ArrayAsWord32#, writeWord8ArrayAsWord32#,
    indexWord8OffAddrAsWord32#, readWord8OffAddrAsWord32#,
    writeWord8OffAddrAsWord32#, indexWord8ArrayAsWord64#,
    readWord8ArrayAsWord64#, writeWord8ArrayAsWord64#,
    indexWord8OffAddrAsWord64#, readWord8OffAddrAsWord64#,
    writeWord8OffAddrAsWord64#, atomicExchangeWordAddr#, atomicCasWordAddr#,
    atomicCasWord8Addr#, atomicCasWord16Addr#, atomicCasWord32Addr#,
    atomicCasWord64Addr#, fetchAddWordAddr#, fetchSubWordAddr#,
    fetchAndWordAddr#, fetchNandWordAddr#, fetchOrWordAddr#,
    fetchXorWordAddr#, atomicReadWordAddr#, atomicWriteWordAddr#,
    isByteArrayWeaklyPinned#, isMutableByteArrayWeaklyPinned#
  ) where

import Data.Word (Word)
import GHC.PrimOps

indexWordArray# :: ByteArray# -> Int -> Word
indexWordArray# = yale_indexWordArray#
readWordArray# :: MutableByteArray# s -> Int -> State# s -> (State# s, Word)
readWordArray# = yale_readWordArray#
writeWordArray# :: MutableByteArray# s -> Int -> Word -> State# s -> State# s
writeWordArray# = yale_writeWordArray#
indexWordOffAddr# :: Addr# -> Int -> Word
indexWordOffAddr# = yale_indexWordOffAddr#
readWordOffAddr# :: Addr# -> Int -> State# s -> (State# s, Word)
readWordOffAddr# = yale_readWordOffAddr#
writeWordOffAddr# :: Addr# -> Int -> Word -> State# s -> State# s
writeWordOffAddr# = yale_writeWordOffAddr#
primSetWordArray# :: MutableByteArray# s -> Int -> Int -> Word -> State# s -> State# s
primSetWordArray# = yale_primSetWordArray#
primSetWordOffAddr# :: Addr# -> Int -> Int -> Word -> State# s -> State# s
primSetWordOffAddr# = yale_primSetWordOffAddr#
indexWord8Array# :: ByteArray# -> Int -> Word
indexWord8Array# = yale_indexWord8Array#
readWord8Array# :: MutableByteArray# s -> Int -> State# s -> (State# s, Word)
readWord8Array# = yale_readWord8Array#
writeWord8Array# :: MutableByteArray# s -> Int -> Word -> State# s -> State# s
writeWord8Array# = yale_writeWord8Array#
indexWord8OffAddr# :: Addr# -> Int -> Word
indexWord8OffAddr# = yale_indexWord8OffAddr#
readWord8OffAddr# :: Addr# -> Int -> State# s -> (State# s, Word)
readWord8OffAddr# = yale_readWord8OffAddr#
writeWord8OffAddr# :: Addr# -> Int -> Word -> State# s -> State# s
writeWord8OffAddr# = yale_writeWord8OffAddr#
primSetWord8Array# :: MutableByteArray# s -> Int -> Int -> Word -> State# s -> State# s
primSetWord8Array# = yale_primSetWord8Array#
primSetWord8OffAddr# :: Addr# -> Int -> Int -> Word -> State# s -> State# s
primSetWord8OffAddr# = yale_primSetWord8OffAddr#
indexWord16Array# :: ByteArray# -> Int -> Word
indexWord16Array# = yale_indexWord16Array#
readWord16Array# :: MutableByteArray# s -> Int -> State# s -> (State# s, Word)
readWord16Array# = yale_readWord16Array#
writeWord16Array# :: MutableByteArray# s -> Int -> Word -> State# s -> State# s
writeWord16Array# = yale_writeWord16Array#
indexWord16OffAddr# :: Addr# -> Int -> Word
indexWord16OffAddr# = yale_indexWord16OffAddr#
readWord16OffAddr# :: Addr# -> Int -> State# s -> (State# s, Word)
readWord16OffAddr# = yale_readWord16OffAddr#
writeWord16OffAddr# :: Addr# -> Int -> Word -> State# s -> State# s
writeWord16OffAddr# = yale_writeWord16OffAddr#
primSetWord16Array# :: MutableByteArray# s -> Int -> Int -> Word -> State# s -> State# s
primSetWord16Array# = yale_primSetWord16Array#
primSetWord16OffAddr# :: Addr# -> Int -> Int -> Word -> State# s -> State# s
primSetWord16OffAddr# = yale_primSetWord16OffAddr#
indexWord32Array# :: ByteArray# -> Int -> Word
indexWord32Array# = yale_indexWord32Array#
readWord32Array# :: MutableByteArray# s -> Int -> State# s -> (State# s, Word)
readWord32Array# = yale_readWord32Array#
writeWord32Array# :: MutableByteArray# s -> Int -> Word -> State# s -> State# s
writeWord32Array# = yale_writeWord32Array#
indexWord32OffAddr# :: Addr# -> Int -> Word
indexWord32OffAddr# = yale_indexWord32OffAddr#
readWord32OffAddr# :: Addr# -> Int -> State# s -> (State# s, Word)
readWord32OffAddr# = yale_readWord32OffAddr#
writeWord32OffAddr# :: Addr# -> Int -> Word -> State# s -> State# s
writeWord32OffAddr# = yale_writeWord32OffAddr#
primSetWord32Array# :: MutableByteArray# s -> Int -> Int -> Word -> State# s -> State# s
primSetWord32Array# = yale_primSetWord32Array#
primSetWord32OffAddr# :: Addr# -> Int -> Int -> Word -> State# s -> State# s
primSetWord32OffAddr# = yale_primSetWord32OffAddr#
indexWord64Array# :: ByteArray# -> Int -> Word
indexWord64Array# = yale_indexWord64Array#
readWord64Array# :: MutableByteArray# s -> Int -> State# s -> (State# s, Word)
readWord64Array# = yale_readWord64Array#
writeWord64Array# :: MutableByteArray# s -> Int -> Word -> State# s -> State# s
writeWord64Array# = yale_writeWord64Array#
indexWord64OffAddr# :: Addr# -> Int -> Word
indexWord64OffAddr# = yale_indexWord64OffAddr#
readWord64OffAddr# :: Addr# -> Int -> State# s -> (State# s, Word)
readWord64OffAddr# = yale_readWord64OffAddr#
writeWord64OffAddr# :: Addr# -> Int -> Word -> State# s -> State# s
writeWord64OffAddr# = yale_writeWord64OffAddr#
primSetWord64Array# :: MutableByteArray# s -> Int -> Int -> Word -> State# s -> State# s
primSetWord64Array# = yale_primSetWord64Array#
primSetWord64OffAddr# :: Addr# -> Int -> Int -> Word -> State# s -> State# s
primSetWord64OffAddr# = yale_primSetWord64OffAddr#
indexWord8ArrayAsWord# :: ByteArray# -> Int -> Word
indexWord8ArrayAsWord# = yale_indexWord8ArrayAsWord#
readWord8ArrayAsWord# :: MutableByteArray# s -> Int -> State# s -> (State# s, Word)
readWord8ArrayAsWord# = yale_readWord8ArrayAsWord#
writeWord8ArrayAsWord# :: MutableByteArray# s -> Int -> Word -> State# s -> State# s
writeWord8ArrayAsWord# = yale_writeWord8ArrayAsWord#
indexWord8OffAddrAsWord# :: Addr# -> Int -> Word
indexWord8OffAddrAsWord# = yale_indexWord8OffAddrAsWord#
readWord8OffAddrAsWord# :: Addr# -> Int -> State# s -> (State# s, Word)
readWord8OffAddrAsWord# = yale_readWord8OffAddrAsWord#
writeWord8OffAddrAsWord# :: Addr# -> Int -> Word -> State# s -> State# s
writeWord8OffAddrAsWord# = yale_writeWord8OffAddrAsWord#
indexWord8ArrayAsWord16# :: ByteArray# -> Int -> Word
indexWord8ArrayAsWord16# = yale_indexWord8ArrayAsWord16#
readWord8ArrayAsWord16# :: MutableByteArray# s -> Int -> State# s -> (State# s, Word)
readWord8ArrayAsWord16# = yale_readWord8ArrayAsWord16#
writeWord8ArrayAsWord16# :: MutableByteArray# s -> Int -> Word -> State# s -> State# s
writeWord8ArrayAsWord16# = yale_writeWord8ArrayAsWord16#
indexWord8OffAddrAsWord16# :: Addr# -> Int -> Word
indexWord8OffAddrAsWord16# = yale_indexWord8OffAddrAsWord16#
readWord8OffAddrAsWord16# :: Addr# -> Int -> State# s -> (State# s, Word)
readWord8OffAddrAsWord16# = yale_readWord8OffAddrAsWord16#
writeWord8OffAddrAsWord16# :: Addr# -> Int -> Word -> State# s -> State# s
writeWord8OffAddrAsWord16# = yale_writeWord8OffAddrAsWord16#
indexWord8ArrayAsWord32# :: ByteArray# -> Int -> Word
indexWord8ArrayAsWord32# = yale_indexWord8ArrayAsWord32#
readWord8ArrayAsWord32# :: MutableByteArray# s -> Int -> State# s -> (State# s, Word)
readWord8ArrayAsWord32# = yale_readWord8ArrayAsWord32#
writeWord8ArrayAsWord32# :: MutableByteArray# s -> Int -> Word -> State# s -> State# s
writeWord8ArrayAsWord32# = yale_writeWord8ArrayAsWord32#
indexWord8OffAddrAsWord32# :: Addr# -> Int -> Word
indexWord8OffAddrAsWord32# = yale_indexWord8OffAddrAsWord32#
readWord8OffAddrAsWord32# :: Addr# -> Int -> State# s -> (State# s, Word)
readWord8OffAddrAsWord32# = yale_readWord8OffAddrAsWord32#
writeWord8OffAddrAsWord32# :: Addr# -> Int -> Word -> State# s -> State# s
writeWord8OffAddrAsWord32# = yale_writeWord8OffAddrAsWord32#
indexWord8ArrayAsWord64# :: ByteArray# -> Int -> Word
indexWord8ArrayAsWord64# = yale_indexWord8ArrayAsWord64#
readWord8ArrayAsWord64# :: MutableByteArray# s -> Int -> State# s -> (State# s, Word)
readWord8ArrayAsWord64# = yale_readWord8ArrayAsWord64#
writeWord8ArrayAsWord64# :: MutableByteArray# s -> Int -> Word -> State# s -> State# s
writeWord8ArrayAsWord64# = yale_writeWord8ArrayAsWord64#
indexWord8OffAddrAsWord64# :: Addr# -> Int -> Word
indexWord8OffAddrAsWord64# = yale_indexWord8OffAddrAsWord64#
readWord8OffAddrAsWord64# :: Addr# -> Int -> State# s -> (State# s, Word)
readWord8OffAddrAsWord64# = yale_readWord8OffAddrAsWord64#
writeWord8OffAddrAsWord64# :: Addr# -> Int -> Word -> State# s -> State# s
writeWord8OffAddrAsWord64# = yale_writeWord8OffAddrAsWord64#
atomicExchangeWordAddr# :: Addr# -> Word -> State# s -> (State# s, Word)
atomicExchangeWordAddr# = yale_atomicExchangeWordAddr#
atomicCasWordAddr# :: Addr# -> Word -> Word -> State# s -> (State# s, Word)
atomicCasWordAddr# = yale_atomicCasWordAddr#
atomicCasWord8Addr# :: Addr# -> Word -> Word -> State# s -> (State# s, Word)
atomicCasWord8Addr# = yale_atomicCasWord8Addr#
atomicCasWord16Addr# :: Addr# -> Word -> Word -> State# s -> (State# s, Word)
atomicCasWord16Addr# = yale_atomicCasWord16Addr#
atomicCasWord32Addr# :: Addr# -> Word -> Word -> State# s -> (State# s, Word)
atomicCasWord32Addr# = yale_atomicCasWord32Addr#
atomicCasWord64Addr# :: Addr# -> Word -> Word -> State# s -> (State# s, Word)
atomicCasWord64Addr# = yale_atomicCasWord64Addr#
fetchAddWordAddr# :: Addr# -> Word -> State# s -> (State# s, Word)
fetchAddWordAddr# = yale_fetchAddWordAddr#
fetchSubWordAddr# :: Addr# -> Word -> State# s -> (State# s, Word)
fetchSubWordAddr# = yale_fetchSubWordAddr#
fetchAndWordAddr# :: Addr# -> Word -> State# s -> (State# s, Word)
fetchAndWordAddr# = yale_fetchAndWordAddr#
fetchNandWordAddr# :: Addr# -> Word -> State# s -> (State# s, Word)
fetchNandWordAddr# = yale_fetchNandWordAddr#
fetchOrWordAddr# :: Addr# -> Word -> State# s -> (State# s, Word)
fetchOrWordAddr# = yale_fetchOrWordAddr#
fetchXorWordAddr# :: Addr# -> Word -> State# s -> (State# s, Word)
fetchXorWordAddr# = yale_fetchXorWordAddr#
atomicReadWordAddr# :: Addr# -> State# s -> (State# s, Word)
atomicReadWordAddr# a = readWordOffAddr# a 0
atomicWriteWordAddr# :: Addr# -> Word -> State# s -> State# s
atomicWriteWordAddr# a = writeWordOffAddr# a 0
isByteArrayWeaklyPinned# :: ByteArray# -> Int
isByteArrayWeaklyPinned# = isByteArrayPinned#
isMutableByteArrayWeaklyPinned# :: MutableByteArray# s -> Int
isMutableByteArrayWeaklyPinned# = isMutableByteArrayPinned#

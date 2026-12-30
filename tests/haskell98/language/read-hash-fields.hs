{-# LANGUAGE MagicHash #-}
-- a derived Read of MagicHash fields: x# is two tokens
data T# a = MkT# { runT# :: a, (###) :: a } deriving (Read, Show)
data U = U# Int | (:#) { un# :: Int } deriving (Read, Show)
main = do
  print (read "MkT# {runT# = 1, (###) = 2}" :: T# Int)
  print (read "U# 3" :: U)
  print (reads "MkT# {runT# = 1, (##) = 2}" :: [(T# Int, String)])

module SpellingB (next) where

import SpellingA

next :: Token -> Token
next (Token n) = Token (n + 1)

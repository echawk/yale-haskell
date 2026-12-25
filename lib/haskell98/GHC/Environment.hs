-- GHC.Environment (base): the arguments with those for the runtime; here
-- the runtime's are not kept.
module GHC.Environment (getFullArgs) where

import System.Environment (getArgs)

getFullArgs :: IO [String]
getFullArgs = getArgs

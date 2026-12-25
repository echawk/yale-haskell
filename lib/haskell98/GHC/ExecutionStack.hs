-- GHC.ExecutionStack (base): GHC's stack from debugging information,
-- which this compiler's programs have none of (as GHC's have not unless
-- built with it).
module GHC.ExecutionStack (Location(..), SrcLoc(..), getStackTrace, showStackTrace) where

data SrcLoc = SrcLoc { sourceFile :: String, sourceLine :: Int, sourceColumn :: Int }

data Location = Location { objectName :: String, functionName :: String,
                           srcLoc :: Maybe SrcLoc }

getStackTrace :: IO (Maybe [Location])
getStackTrace = return Nothing

showStackTrace :: IO (Maybe String)
showStackTrace = return Nothing

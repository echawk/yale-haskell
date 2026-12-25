-- System.Posix.Env (unix): the environment.
module System.Posix.Env (
    getEnv, getEnvDefault, getEnvironmentPrim, getEnvironment,
    setEnvironment, putEnv, setEnv, unsetEnv, clearEnv
  ) where

import qualified System.Environment as E

getEnv :: String -> IO (Maybe String)
getEnv = E.lookupEnv

getEnvDefault :: String -> String -> IO String
getEnvDefault name fallback = fmap (maybe fallback id) (getEnv name)

getEnvironmentPrim :: IO [String]
getEnvironmentPrim = fmap (map (\(k, v) -> k ++ "=" ++ v)) getEnvironment

getEnvironment :: IO [(String, String)]
getEnvironment = E.getEnvironment

setEnvironment :: [(String, String)] -> IO ()
setEnvironment env = clearEnv >> mapM_ (\(k, v) -> setEnv k v True) env

-- "NAME=value"
putEnv :: String -> IO ()
putEnv kv = let (k, v) = break (== '=') kv in setEnv k (drop 1 v) True

-- setEnv name value overwrite
setEnv :: String -> String -> Bool -> IO ()
setEnv name value overwrite = do
  old <- getEnv name
  case old of
    Just _ | not overwrite -> return ()
    _ | null value -> E.unsetEnv name
      | otherwise -> E.setEnv name value

unsetEnv :: String -> IO ()
unsetEnv = E.unsetEnv

clearEnv :: IO ()
clearEnv = getEnvironment >>= mapM_ (unsetEnv . fst)

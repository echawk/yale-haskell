-- A class with no parameters.
-- (its instance, and it as a constraint)
{-# LANGUAGE MultiParamTypeClasses, FlexibleContexts #-}
class Logger where logIt :: String -> IO ()
instance Logger where logIt = putStrLn . ("log: " ++)
f :: Logger => Int -> IO ()
f n = logIt (show n)
main = f 3

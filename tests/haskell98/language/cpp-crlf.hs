{-# LANGUAGE CPP #-}
-- a source with CR LF line ends: a directive has no CR in its last word
#define YES
#ifdef YES
word :: String
word = "defined"
#else
word :: String
word = "undefined"
#endif

main :: IO ()
main = do
  putStrLn word
#if defined(YES) && !defined(NO)
  putStrLn "both"
#endif

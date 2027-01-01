-- show and displayException of a caught error give its call stack, as base 4.17.
module Main where
import Control.Exception
import GHC.Stack
f :: HasCallStack => Int -> Int
f x = if x > 0 then x else error "neg"
-- (without the file's name, which is as the compiler was given it)
say :: String -> IO ()
say = putStrLn . unlines . map short . lines
  where short l = case break (== '.') l of { (a, '.' : r) | take 2 r == "hs" -> last (words (' ' : takeWhile (/= ',') l)) ++ drop 2 r; _ -> l }

main :: IO ()
main = do
  r <- try (evaluate (error "a" :: Int))
  case r of { Left e -> say ("show: " ++ show (e :: SomeException)); Right _ -> pure () }
  r <- try (evaluate (f 0))
  case r of { Left e -> say ("show: " ++ show (e :: ErrorCall)); Right _ -> pure () }
  r <- try (evaluate (f 0))
  case r of { Left (ErrorCall m) -> say ("pat: " ++ m); Right _ -> pure () }
  r <- try (evaluate (f 0))
  case r of { Left (ErrorCallWithLocation m l) -> say ("loc: " ++ m ++ "/" ++ l); Right _ -> pure () }
  r <- try (evaluate (f 0))
  case r of { Left e -> say ("disp: " ++ displayException (e :: SomeException)); Right _ -> pure () }
  r <- try (evaluate (undefined :: Int))
  case r of { Left e -> say ("undef: " ++ show (e :: SomeException)); Right _ -> pure () }
  handle (\e -> say ("h: " ++ show (e :: SomeException))) (throwIO (ErrorCall "plain"))

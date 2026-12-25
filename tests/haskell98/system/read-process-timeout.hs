import Control.Exception
import System.Exit
import System.IO.Error (isDoesNotExistError)
import System.Process
import System.Timeout

-- readProcess: input and output larger than a pipe holds, standard error,
-- exit codes, and a time limit, which ends the process
main :: IO ()
main = do
  r <- timeout 10000000 $ do
    a <- timeout 100000 (readProcess "sleep" ["7200"] "")
    print a
    b <- timeout 100000 (readProcessWithExitCode "sleep" ["7200"] "")
    print b
  print r
  let big = concatMap show [1 .. 60000 :: Int]
  o <- readProcess "cat" [] big
  print (o == big)
  (c, o2, e) <- readCreateProcessWithExitCode
                  (shell "cat; cat /dev/null; echo oops >&2; exit 3") "in\n"
  print (c, o2, e)
  (c2, o3, e2) <- readCreateProcessWithExitCode
                    (shell "head -c 200000 /dev/zero | tr '\\0' x >&2; head -c 200000 /dev/zero | tr '\\0' y") ""
  print (c2, length o3, length e2)
  n <- try (readProcess "/no-such-program" [] "")
  putStrLn (either (\x -> if isDoesNotExistError x then "no such program" else "other") id n)
  f <- try (readProcess "false" [] "") :: IO (Either IOException String)
  putStrLn (either (const "failed") id f)
  u <- readProcess "cat" [] "na\239ve \955\n"
  print u
  (k, _, e3) <- readCreateProcessWithExitCode (shell "echo '\955' >&2; kill -9 $$") ""
  print (k, e3)

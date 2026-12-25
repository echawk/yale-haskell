import System.Exit
import System.IO
import System.Process

main :: IO ()
main = do
  hSetBuffering stdout LineBuffering
  h <- runCommand "echo from the shell; exit 3"
  waitForProcess h >>= print
  h2 <- runProcess "sh" ["-c", "echo $GREETING"] Nothing (Just [("GREETING", "hi"), ("PATH", "/usr/bin:/bin")]) Nothing Nothing Nothing
  waitForProcess h2 >>= print
  (out, r, _err, p) <- (\(a, b, c, d) -> (b, d, c, a)) <$> runInteractiveProcess "cat" [] Nothing Nothing >>= \(o, p, e, i) -> hPutStrLn i "echoed" >> hClose i >> return (o, e, e, p)
  hGetLine out >>= putStrLn
  waitForProcess p >>= print

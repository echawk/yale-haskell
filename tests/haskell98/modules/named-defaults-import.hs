-- NamedDefaults across modules (GHC 9.12).  9.4.7 has no NamedDefaults: the
-- output follows from the User's Guide's rules, and from GHC's own
-- testsuite/tests/default, whose programs these resemble.
import NamedDefA
import NamedDefB ()
import NamedDefC ()

main :: IO ()
main = do
  print mempty                -- NamedDefA's, by NamedDefC too
  putStrLn (pick one)         -- (Bool, Int) has (Int) within it, so it counts
  print 42                    -- still Integer
  print (toInteger 7)

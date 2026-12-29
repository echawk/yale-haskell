-- Full needs Eq (Int -> Int), which does not exist: rejected (by GHC too;
-- Empty, with no field of that type, would not be).
module Main where
import Dialogue (stdout, appendChan, done, abort)

data (Eq a) => Box a = Empty | Full a

f :: Box (Int -> Int)
f = Full id

main = appendChan stdout "unreachable" abort done

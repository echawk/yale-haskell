-- System.Directory's Permissions is a record with functions to set it
import System.Directory

main :: IO ()
main = do
  let f = "permissions-record.tmp"
      p = setOwnerReadable True (setOwnerWritable True emptyPermissions)
  print p
  print (readable p, writable p, executable p, searchable p)
  print (p == emptyPermissions, compare p emptyPermissions, setOwnerExecutable True p)
  writeFile f "x"
  q <- getPermissions f
  setPermissions f (setOwnerExecutable True q)
  getPermissions f >>= print . executable
  removeFile f

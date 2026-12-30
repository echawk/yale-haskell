-- System.IO.Error: the Haskell 2010 library module (Report 2010, Part II), for Yale
-- Haskell's Haskell 98 dialect.  It re-exports the Haskell 98 module IO
-- and the Prelude names the 2010 Report lists, plus what 2010 added.
-- catchIOError, tryIOError and ioeGetErrorType are base's, not the Report's.
module System.IO.Error (
    IOError, userError, mkIOError, annotateIOError,
    isAlreadyExistsError, isDoesNotExistError, isAlreadyInUseError,
    isFullError, isEOFError, isIllegalOperation, isPermissionError,
    isUserError, ioeGetErrorString, ioeGetHandle, ioeGetFileName,
    IOErrorType, alreadyExistsErrorType, doesNotExistErrorType,
    alreadyInUseErrorType, fullErrorType, eofErrorType,
    illegalOperationErrorType, permissionErrorType, userErrorType,
    ioeGetErrorType,
    isAlreadyExistsErrorType, isDoesNotExistErrorType, isAlreadyInUseErrorType,
    isFullErrorType, isEOFErrorType, isIllegalOperationErrorType,
    isPermissionErrorType, isUserErrorType,
    isResourceVanishedError, isResourceVanishedErrorType, resourceVanishedErrorType,
    ioError, catchIOError, tryIOError, modifyIOError,
    ioeGetLocation, ioeSetErrorType, ioeSetErrorString, ioeSetLocation,
    ioeSetHandle, ioeSetFileName
  ) where

import IO
import IOBase(Handle(..), IOErrorType(..))
import IOPrims
import PreludeIO (IOError(..), catch)

alreadyExistsErrorType, doesNotExistErrorType, alreadyInUseErrorType,
  fullErrorType, eofErrorType, illegalOperationErrorType,
  permissionErrorType, userErrorType :: IOErrorType
alreadyExistsErrorType    = IOErrorType 1
doesNotExistErrorType     = IOErrorType 2
alreadyInUseErrorType     = IOErrorType 3
fullErrorType             = IOErrorType 4
eofErrorType              = IOErrorType 5
illegalOperationErrorType = IOErrorType 6
permissionErrorType       = IOErrorType 7
userErrorType             = IOErrorType 8

isAlreadyExistsErrorType, isDoesNotExistErrorType, isAlreadyInUseErrorType,
  isFullErrorType, isEOFErrorType, isIllegalOperationErrorType,
  isPermissionErrorType, isUserErrorType :: IOErrorType -> Bool
isAlreadyExistsErrorType = (== alreadyExistsErrorType)
isDoesNotExistErrorType = (== doesNotExistErrorType)
isAlreadyInUseErrorType = (== alreadyInUseErrorType)
isFullErrorType = (== fullErrorType)
isEOFErrorType = (== eofErrorType)
isIllegalOperationErrorType = (== illegalOperationErrorType)
isPermissionErrorType = (== permissionErrorType)
isUserErrorType = (== userErrorType)

ioeGetErrorType :: IOError -> IOErrorType
ioeGetErrorType (IOError e) = IOErrorType (primIOErrorKind e)

-- An IOError of the given type, location, handle and file name.
mkIOError :: IOErrorType -> String -> Maybe Handle -> Maybe FilePath -> IOError
mkIOError (IOErrorType k) loc mh mpath =
  IOError (primMkIOError k loc (isJustH mh) (handleOf mh)
                         (isJustP mpath) (pathOf mpath))

-- Another location for the error, and a handle and file name where given.
annotateIOError :: IOError -> String -> Maybe Handle -> Maybe FilePath -> IOError
annotateIOError (IOError e) loc mh mpath =
  IOError (primAnnotateIOError e loc (isJustH mh) (handleOf mh)
                               (isJustP mpath) (pathOf mpath))

isJustH :: Maybe Handle -> Bool
isJustH (Just _) = True
isJustH Nothing  = False

handleOf :: Maybe Handle -> HandleObj
handleOf (Just (Handle h)) = h
handleOf Nothing           = primStdin   -- unused: the flag is False

isJustP :: Maybe FilePath -> Bool
isJustP (Just _) = True
isJustP Nothing  = False

pathOf :: Maybe FilePath -> String
pathOf (Just p) = p
pathOf Nothing  = ""

catchIOError :: IO a -> (IOError -> IO a) -> IO a
catchIOError = catch

tryIOError :: IO a -> IO (Either IOError a)
tryIOError = try

ioeGetLocation :: IOError -> String
ioeGetLocation (IOError e) = primIOErrorLocation e

ioeSetErrorType :: IOError -> IOErrorType -> IOError
ioeSetErrorType ioe@(IOError e) (IOErrorType k) =
  IOError (primIOErrorWith e k (ioeGetLocation ioe) (ioeDescription ioe))

ioeSetErrorString :: IOError -> String -> IOError
ioeSetErrorString ioe@(IOError e) s =
  IOError (primIOErrorWith e (primIOErrorKind e) (ioeGetLocation ioe) s)

ioeSetLocation :: IOError -> String -> IOError
ioeSetLocation ioe@(IOError e) loc =
  IOError (primIOErrorWith e (primIOErrorKind e) loc (ioeDescription ioe))

ioeDescription :: IOError -> String
ioeDescription (IOError e) = primIOErrorDescription e

ioeSetHandle :: IOError -> Handle -> IOError
ioeSetHandle ioe h = annotateIOError ioe (ioeGetLocation ioe) (Just h) Nothing

ioeSetFileName :: IOError -> FilePath -> IOError
ioeSetFileName ioe f = annotateIOError ioe (ioeGetLocation ioe) Nothing (Just f)

modifyIOError :: (IOError -> IOError) -> IO a -> IO a
modifyIOError f io = catchIOError io (\e -> ioError (f e))

resourceVanishedErrorType :: IOErrorType
resourceVanishedErrorType = IOErrorType 9

isResourceVanishedErrorType :: IOErrorType -> Bool
isResourceVanishedErrorType = (== resourceVanishedErrorType)

isResourceVanishedError :: IOError -> Bool
isResourceVanishedError = isResourceVanishedErrorType . ioeGetErrorType

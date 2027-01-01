{-# LANGUAGE PatternSynonyms, ViewPatterns, ImplicitParams, DataKinds,
             FlexibleContexts #-}
-- Control.Exception (base, a subset), for Yale Haskell's Haskell 98
-- dialect.  An exception is a Lisp condition (src/base/base-runtime.lisp):
-- an IOError, an ErrorCall (error, a failed pattern match) or an
-- ArithException (division by zero).  catch and try catch all three,
-- including runtime errors raised by pure code evaluated inside the
-- action.  The SomeException constructor holds the host's condition,
-- which Show shows.  A program's own exception types (instance Exception
-- T, with the default methods) are thrown as a condition holding the
-- value as a Dynamic (Typeable is built in), so catch, try and catches
-- find them by type, as in base.  ExitCode is an Exception, for handlers
-- that rethrow it (Agda's main), but exitWith is not caught.
module Control.Exception (
    SomeException(SomeException), IOException, ErrorCall(ErrorCall, ErrorCallWithLocation),
    ArithException(..),
    PatternMatchFail(..), RecSelError(..), RecConError(..), RecUpdError(..),
    NoMethodError(..), TypeError(..),
    AsyncException(..), AssertionFailed(AssertionFailed),
    SomeAsyncException(SomeAsyncException), asyncExceptionToException,
    asyncExceptionFromException, BlockedIndefinitelyOnMVar(..),
    BlockedIndefinitelyOnSTM(..), Deadlock(..), NonTermination(..),
    NestedAtomically(..), ArrayException(..), AllocationLimitExceeded(..),
    CompactionFailed(..),
    interruptible,
    Exception(toException, fromException, displayException),
    Handler(Handler), catches, catchJust, handleJust, tryJust,
    catch, handle, try, evaluate, throw, throwIO,
    bracket, bracket_, bracketOnError, finally, onException,
    mask, mask_, uninterruptibleMask, uninterruptibleMask_, assert, throwTo,
    MaskingState(..), getMaskingState, allowInterrupt, mapException, ioError
  ) where

import Prelude hiding (catch)
import PreludeIO (IOError(..))
import PreludeModern (IP, CallStack, callStackText)
import BasePrims
import Data.Typeable (Typeable)
import Data.Dynamic (Dynamic, toDyn, fromDynamic)
import System.Exit (ExitCode(ExitSuccess, ExitFailure))
import ConcurrentBase (ThreadId(..), withMaskState)
import ConcurrentPrims (primThrowTo, primGetMask)
import System.IO.Unsafe (unsafePerformIO)

data SomeException = MkSomeException !Exc

-- As base's constructor of any exception; matched, it gives the host's
-- condition, an exception too.
pattern SomeException e <- MkSomeException e where SomeException e = someException e

someException :: Exception e => e -> SomeException
someException e
  | Just x <- fromDynamic d = MkSomeException x
  | Just x <- fromDynamic d = toException (x :: IOError)
  | Just x <- fromDynamic d = toException (x :: ErrorCall)
  | Just x <- fromDynamic d = toException (x :: ArithException)
  | otherwise               = userException e
  where d = toDyn e

userException :: Exception e => e -> SomeException
userException e = MkSomeException (primMakeUserExc (show e) (UserExc (toDyn e) (displayException e)))

-- What the condition of a program's own exception type holds: the exception,
-- and what displayException gives for it.
data UserExc = UserExc Dynamic String

userValue :: Typeable e => Exc -> Maybe e
userValue x = case primExcValue x of UserExc d _ -> fromDynamic d

type IOException = IOError

-- the message, and where error was called: GHC.Stack's lines, or ""
data ErrorCall = ErrorCallWithLocation String String
  deriving (Eq, Ord)

pattern ErrorCall :: String -> ErrorCall
pattern ErrorCall err <- ErrorCallWithLocation err _
  where ErrorCall err = ErrorCallWithLocation err ""
{-# COMPLETE ErrorCall #-}

data ArithException = Overflow | Underflow | LossOfPrecision | DivideByZero
                    | Denormal | RatioZeroDenominator
  deriving (Eq, Ord)

-- the constructor's number, as base-runtime.lisp's haskell-arith-error has it
arithCode :: ArithException -> Int
arithCode e = case e of
  Overflow -> 0; Underflow -> 1; LossOfPrecision -> 2; DivideByZero -> 3
  Denormal -> 4; RatioZeroDenominator -> 5

arithFromCode :: Int -> ArithException
arithFromCode n = [Overflow, Underflow, LossOfPrecision, DivideByZero,
                   Denormal, RatioZeroDenominator] !! n

instance Show SomeException where
  showsPrec _ (MkSomeException e) = showString (excText e)

-- The exception inside a SomeException: matching (SomeException e) and
-- showing e works as with base's existential SomeException.
instance Show Exc where
  showsPrec _ e = showString (excText e)

instance Show ErrorCall where
  showsPrec _ (ErrorCallWithLocation m l) = showString (withLocation m l)

instance Show ArithException where
  showsPrec _ e = showString (primExcMessage (primMakeArithError (arithCode e)))

class (Typeable e, Show e) => Exception e where
  toException      :: e -> SomeException
  fromException    :: SomeException -> Maybe e
  displayException :: e -> String

  toException = userException
  fromException (MkSomeException x)
    | primExcKind x == 3 = userValue x
    | otherwise          = Nothing
  displayException = show

instance Exception SomeException where
  toException = id
  fromException = Just
  displayException (MkSomeException e) = excDisplay e

-- (the exception a match on SomeException e gives: tasty-hunit's
-- \(SomeException ex) -> displayException ex)
instance Exception Exc where
  toException = MkSomeException
  fromException (MkSomeException e) = Just e
  displayException = excDisplay

instance Exception IOError where
  toException (IOError obj) = MkSomeException (primObjToExc obj)
  fromException (MkSomeException e)
    | primExcKind e == 0 = Just (IOError (primExcToObj e))
    | otherwise          = Nothing

instance Exception ErrorCall where
  toException (ErrorCallWithLocation m l) = MkSomeException (primMakeErrorCall m l)
  fromException (MkSomeException e)
    | primExcKind e == 1, NotRuntimes <- runtimeError m = Just (ErrorCallWithLocation m (primExcLocation e))
    | otherwise          = Nothing
    where m = primExcMessage e

instance Exception ArithException where
  toException a = MkSomeException (primMakeArithError (arithCode a))
  fromException (MkSomeException e)
    | primExcKind e == 2 = Just (arithFromCode (primArithCode e))
    | otherwise          = Nothing

catch :: Exception e => IO a -> (e -> IO a) -> IO a
catch action handler =
  primCatchAny action (\e -> case fromException (MkSomeException e) of
                               Just x  -> handler x
                               Nothing -> primThrowExc e)

-- A handler for one exception type, for catches.
data Handler a = forall e . Exception e => Handler (e -> IO a)

-- The first handler whose type the exception has.
catches :: IO a -> [Handler a] -> IO a
catches action handlers = action `catch` \e -> pick handlers e
  where pick [] e = throwIO (e :: SomeException)
        pick (Handler h : hs) e = case fromException e of
                                    Just x  -> h x
                                    Nothing -> pick hs e

catchJust :: Exception e => (e -> Maybe b) -> IO a -> (b -> IO a) -> IO a
catchJust p a handler = a `catch` \e -> case p e of
                                          Nothing -> throwIO e
                                          Just b  -> handler b

handleJust :: Exception e => (e -> Maybe b) -> (b -> IO a) -> IO a -> IO a
handleJust p handler a = catchJust p a handler

tryJust :: Exception e => (e -> Maybe b) -> IO a -> IO (Either b a)
tryJust p a = catchJust p (fmap Right a) (return . Left)

-- Asynchronous exceptions: throwTo's (killThread's ThreadKilled).
data AsyncException = StackOverflow | HeapOverflow | ThreadKilled | UserInterrupt
  deriving (Eq, Ord)

instance Show AsyncException where
  showsPrec _ StackOverflow = showString "stack overflow"
  showsPrec _ HeapOverflow = showString "heap overflow"
  showsPrec _ ThreadKilled = showString "thread killed"
  showsPrec _ UserInterrupt = showString "user interrupt"

-- (a stack overflow is the runtime's)
instance Exception AsyncException where
  toException = asyncExceptionToException
  fromException x
    | Just e <- fromRuntime Stack (const StackOverflow) x = Just e
    | otherwise = asyncExceptionFromException x

-- The class of asynchronous exceptions, as base's: an exception type
-- that is one has toException = asyncExceptionToException and
-- fromException = asyncExceptionFromException.
data SomeAsyncException = forall e . Exception e => SomeAsyncException e

instance Show SomeAsyncException where
  showsPrec p (SomeAsyncException e) = showsPrec p e

instance Exception SomeAsyncException where
  fromException x@(MkSomeException e)
    | primExcKind e == 3 = userValue e
    | otherwise = fromRuntime Stack (const (SomeAsyncException StackOverflow)) x

asyncExceptionToException :: Exception e => e -> SomeException
asyncExceptionToException = toException . SomeAsyncException

asyncExceptionFromException :: Exception e => SomeException -> Maybe e
asyncExceptionFromException x = case fromException x of
  Just (SomeAsyncException a) -> fromDynamic (toDyn a)
  Nothing -> Nothing

-- Raised by GHC's runtime when a thread can never be woken; here a
-- blocking operation that cannot proceed fails with them.
data BlockedIndefinitelyOnMVar = BlockedIndefinitelyOnMVar

instance Show BlockedIndefinitelyOnMVar where
  showsPrec _ _ = showString "thread blocked indefinitely in an MVar operation"

instance Exception BlockedIndefinitelyOnMVar

data BlockedIndefinitelyOnSTM = BlockedIndefinitelyOnSTM

instance Show BlockedIndefinitelyOnSTM where
  showsPrec _ _ = showString "thread blocked indefinitely in an STM transaction"

instance Exception BlockedIndefinitelyOnSTM

data Deadlock = Deadlock

instance Show Deadlock where
  showsPrec _ _ = showString "<<deadlock>>"

instance Exception Deadlock

withLocation :: String -> String -> String
withLocation m "" = m
withLocation m l  = m ++ "\n" ++ l

-- The exceptions base's runtime raises for a failed match, a missing
-- record field or method, a deferred type error, an infinite loop, a stack
-- overflow.  Yale Haskell's runtime raises an error call for each, told by
-- its message.
data RuntimeError = NotRuntimes | MatchFail | SelError | ConError | NoMethod | Deferred
                  | Loop | Stack
  deriving Eq

runtimeError :: String -> RuntimeError
runtimeError m = case m of
  'N':_ | starts "No match in record selector "          -> SelError
  '<':_ | m == "<<loop>>"                                -> Loop
  's':_ | m == "stack overflow"                          -> Stack
  _     | ends "(deferred type error)"                   -> Deferred
  _                                                      -> placed (words m)
  where
    starts p = take (length p) m == p
    ends s = drop (length m - length s) m == s
    -- "FILE:LINE:COLUMN: Non-exhaustive patterns in function f"
    placed (w : ws) | last w == ':' = case ws of
      "Non-exhaustive" : k : "in" : _
        | k == "patterns" || k == "guards"               -> MatchFail
      "Missing" : "field" : "in" : "record" : "construction" : _
                                                         -> ConError
      "No" : "instance" : "nor" : "default" : "method" : _
                                                         -> NoMethod
      _                                                  -> placed ws
    placed (_ : ws) = placed ws
    placed []       = NotRuntimes

-- The runtime's error of this kind, or one thrown as the type's own value.
fromRuntime :: Typeable e => RuntimeError -> (String -> e) -> SomeException -> Maybe e
fromRuntime k con (MkSomeException x) = case primExcKind x of
  3 -> userValue x
  1 | runtimeError (primExcMessage x) == k -> Just (con (excText x))
  _ -> Nothing

-- An exception's text.  Those of a failed match, a missing field or method
-- end with a newline in base.
excDisplay :: Exc -> String
excDisplay x
  | primExcKind x == 3 = case primExcValue x of UserExc _ s -> s
  | otherwise          = excText x

excText :: Exc -> String
excText e
  | primExcKind e == 1, runtimeError m `elem` [MatchFail, ConError, NoMethod] = m ++ "\n"
  | otherwise = withLocation m (primExcLocation e)
  where m = primExcMessage e

newtype PatternMatchFail = PatternMatchFail String
newtype RecSelError = RecSelError String
newtype RecConError = RecConError String
newtype RecUpdError = RecUpdError String
newtype NoMethodError = NoMethodError String
newtype TypeError = TypeError String

instance Show PatternMatchFail where showsPrec _ (PatternMatchFail m) = showString m
instance Show RecSelError where showsPrec _ (RecSelError m) = showString m
instance Show RecConError where showsPrec _ (RecConError m) = showString m
instance Show RecUpdError where showsPrec _ (RecUpdError m) = showString m
instance Show NoMethodError where showsPrec _ (NoMethodError m) = showString m
instance Show TypeError where showsPrec _ (TypeError m) = showString m

instance Exception PatternMatchFail where
  fromException = fromRuntime MatchFail PatternMatchFail
instance Exception RecSelError where
  fromException = fromRuntime SelError RecSelError
instance Exception RecConError where
  fromException = fromRuntime ConError RecConError
instance Exception RecUpdError
instance Exception NoMethodError where
  fromException = fromRuntime NoMethod NoMethodError
instance Exception TypeError where
  fromException = fromRuntime Deferred TypeError

data NonTermination = NonTermination

instance Show NonTermination where
  showsPrec _ _ = showString "<<loop>>"

instance Exception NonTermination where
  fromException = fromRuntime Loop (const NonTermination)

-- (thrown only by programs: an array index out of bounds is an error call,
-- and no allocation limit is kept)
data ArrayException = IndexOutOfBounds String | UndefinedElement String
  deriving (Eq, Ord)

instance Show ArrayException where
  showsPrec _ (IndexOutOfBounds s) = showString "array index out of range" . explain s
  showsPrec _ (UndefinedElement s) = showString "undefined array element" . explain s

explain :: String -> ShowS
explain s = if null s then id else showString ": " . showString s

instance Exception ArrayException

data AllocationLimitExceeded = AllocationLimitExceeded

instance Show AllocationLimitExceeded where
  showsPrec _ _ = showString "allocation limit exceeded"

instance Exception AllocationLimitExceeded where
  toException = asyncExceptionToException
  fromException = asyncExceptionFromException

data NestedAtomically = NestedAtomically

instance Show NestedAtomically where
  showsPrec _ _ = showString "Control.Concurrent.STM.atomically was nested"

instance Exception NestedAtomically

-- Asynchronous exceptions (throwTo, killThread): masking state is the
-- runtime's, per thread (src/base/concurrent-runtime.lisp)
data MaskingState = Unmasked | MaskedInterruptible | MaskedUninterruptible
  deriving (Eq, Ord, Show)

getMaskingState :: IO MaskingState
getMaskingState = do
  m <- primGetMask
  return (case m of { 0 -> Unmasked; 1 -> MaskedInterruptible; _ -> MaskedUninterruptible })

interruptible :: IO a -> IO a
interruptible act = do
  m <- primGetMask
  if m == 1 then withMaskState 0 act else act

allowInterrupt :: IO ()
allowInterrupt = interruptible (return ())

-- the exception, raised in the thread (at once in this one); waits for
-- nothing
throwTo :: Exception e => ThreadId -> e -> IO ()
throwTo (ThreadId n) e = case toException e of MkSomeException x -> primThrowTo n x

mapException :: (Exception e1, Exception e2) => (e1 -> e2) -> a -> a
mapException f v = unsafePerformIO (catch (evaluate v) (\ x -> throwIO (f x)))

newtype AssertionFailed = AssertionFailed String

instance Show AssertionFailed where
  showsPrec _ (AssertionFailed s) = showString s

instance Exception AssertionFailed

-- exitWith's exception (base-runtime.lisp's haskell-exit): caught as an
-- ExitCode, as GHC's, by a handler around it; past every handler, the
-- program exits with it
instance Exception ExitCode where
  toException ExitSuccess = MkSomeException (primMakeExit 0)
  toException (ExitFailure n) = MkSomeException (primMakeExit n)
  fromException (MkSomeException e)
    | primExcKind e == 4 = Just (if primExitCode e == 0 then ExitSuccess
                                 else ExitFailure (primExitCode e))
    | otherwise          = Nothing

handle :: Exception e => (e -> IO a) -> IO a -> IO a
handle = flip catch

try :: Exception e => IO a -> IO (Either e a)
try a = catch (a >>= \v -> return (Right v)) (\e -> return (Left e))

evaluate :: a -> IO a
evaluate = primEvaluate

throw :: Exception e => e -> a
throw e = case toException e of MkSomeException x -> primThrowExc x

throwIO :: Exception e => e -> IO a
throwIO e = return () >>= \_ -> throw e

onException :: IO a -> IO b -> IO a
onException io what =
  io `catch` \e -> what >> throwIO (e :: SomeException)

bracket :: IO a -> (a -> IO b) -> (a -> IO c) -> IO c
bracket before after thing = mask $ \restore -> do
  a <- before
  r <- restore (thing a) `onException` after a
  _ <- after a
  return r

bracket_ :: IO a -> IO b -> IO c -> IO c
bracket_ before after thing = bracket before (const after) (const thing)

bracketOnError :: IO a -> (a -> IO b) -> (a -> IO c) -> IO c
bracketOnError before after thing = mask $ \restore -> do
  a <- before
  restore (thing a) `onException` after a

finally :: IO a -> IO b -> IO a
finally a sequel = mask $ \restore -> do
  r <- restore a `onException` sequel
  _ <- sequel
  return r

-- f runs masked; its argument runs an action in the state before
mask :: ((forall c . IO c -> IO c) -> IO b) -> IO b
mask f = do
  old <- primGetMask
  if old == 0
    then withMaskState 1 (f (withMaskState 0))
    else f (withMaskState old)

uninterruptibleMask :: ((forall c . IO c -> IO c) -> IO b) -> IO b
uninterruptibleMask f = do
  old <- primGetMask
  if old == 2
    then f (withMaskState 2)
    else withMaskState 2 (f (withMaskState old))

mask_ :: IO a -> IO a
mask_ act = mask (\_ -> act)

uninterruptibleMask_ :: IO a -> IO a
uninterruptibleMask_ act = uninterruptibleMask (\_ -> act)

-- (checked always, as GHC does without -O)
assert :: IP "callStack" CallStack => Bool -> a -> a
assert True x  = x
assert False _ = throw (AssertionFailed
  ("Assertion failed\n" ++ callStackText ?callStack))

instance Functor Handler where
  fmap f (Handler h) = Handler (fmap f . h)

instance Exception Dynamic

newtype CompactionFailed = CompactionFailed String
instance Show CompactionFailed where
  showsPrec _ (CompactionFailed why) = showString ("compaction failed: " ++ why)
instance Exception CompactionFailed

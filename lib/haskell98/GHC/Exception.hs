-- GHC.Exception (base): throwing, the arithmetic exceptions, and call
-- stacks shown.
module GHC.Exception (
    module GHC.Exception.Type, throw, ErrorCall(..), errorCallException,
    errorCallWithCallStackException, CallStack, fromCallSiteList,
    getCallStack, prettyCallStack, prettyCallStackLines, showCCSStack,
    SrcLoc(..), prettySrcLoc
  ) where

import Control.Exception (ErrorCall(..), throw)
import GHC.Exception.Type
import GHC.Stack

errorCallException :: String -> SomeException
errorCallException s = toException (ErrorCall s)

errorCallWithCallStackException :: String -> CallStack -> SomeException
errorCallWithCallStackException s stk = toException (ErrorCallWithLocation s (prettyCallStack stk))

prettyCallStackLines :: CallStack -> [String]
prettyCallStackLines = lines . prettyCallStack

showCCSStack :: [String] -> [String]
showCCSStack [] = []
showCCSStack stk = "CallStack (from -prof):" : map ("  " ++) (reverse stk)

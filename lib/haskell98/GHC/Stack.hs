{-# LANGUAGE DataKinds, FlexibleInstances, MultiParamTypeClasses, ImplicitParams,
             ConstraintKinds, RankNTypes #-}
-- GHC.Stack (base).  HasCallStack is the implicit parameter ?callStack; the
-- compiler makes the stacks (PreludeModern's CallStack,
-- src/compiler/type/call-stacks.mumble).
module GHC.Stack (
    HasCallStack, CallStack, SrcLoc(..),
    callStack, emptyCallStack, freezeCallStack, fromCallSiteList,
    getCallStack, popCallStack, prettyCallStack, prettySrcLoc,
    pushCallStack, withFrozenCallStack, currentCallStack,
    module GHC.Stack.CCS
  ) where

import GHC.Stack.CCS hiding (currentCallStack)

import PreludeModern (IP(..), CallStack(..), SrcLoc(..), callStackText, callSiteText)

type HasCallStack = IP "callStack" CallStack

instance Show CallStack where
  showsPrec _ = shows . getCallStack

-- For an unknown type of ?callStack: improvement by the class's functional
-- dependency (its value is never this one).
instance IP "callStack" CallStack where
  ip = EmptyCallStack

callStack :: HasCallStack => CallStack
callStack = case ?callStack of
  EmptyCallStack -> EmptyCallStack
  s              -> popCallStack s

emptyCallStack :: CallStack
emptyCallStack = EmptyCallStack

freezeCallStack :: CallStack -> CallStack
freezeCallStack = FreezeCallStack

fromCallSiteList :: [(String, SrcLoc)] -> CallStack
fromCallSiteList = foldr (\(f, l) s -> PushCallStack f l s) EmptyCallStack

getCallStack :: CallStack -> [(String, SrcLoc)]
getCallStack EmptyCallStack        = []
getCallStack (PushCallStack f l s) = (f, l) : getCallStack s
getCallStack (FreezeCallStack s)   = getCallStack s

popCallStack :: CallStack -> CallStack
popCallStack EmptyCallStack        = EmptyCallStack
popCallStack (PushCallStack _ _ s) = s
popCallStack s                     = s

pushCallStack :: (String, SrcLoc) -> CallStack -> CallStack
pushCallStack (f, l) s = case s of
  FreezeCallStack _ -> s
  _                 -> PushCallStack f l s

prettySrcLoc :: SrcLoc -> String
prettySrcLoc (SrcLoc p m file l c _ _) =
  file ++ ":" ++ show l ++ ":" ++ show c ++ " in " ++ p ++ ":" ++ m

prettyCallStack :: CallStack -> String
prettyCallStack = callStackText

-- The call of withFrozenCallStack itself is not on the stack it freezes.
withFrozenCallStack :: HasCallStack => (HasCallStack => a) -> a
withFrozenCallStack do_this =
  let ?callStack = freezeCallStack (popCallStack callStack)
  in do_this

currentCallStack :: IO [String]
currentCallStack = return []

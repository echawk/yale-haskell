-- GHC.Conc.IO (base)
module GHC.Conc.IO (
    ensureIOManagerIsRunning, ioManagerCapabilitiesChanged,
    interruptIOManager, threadDelay, registerDelay, threadWaitRead,
    threadWaitWrite, threadWaitReadSTM, threadWaitWriteSTM, closeFdWith
  ) where

import Control.Concurrent
import Control.Concurrent.STM.TVar (registerDelay)
import GHC.Conc (closeFdWith)

ensureIOManagerIsRunning, ioManagerCapabilitiesChanged, interruptIOManager :: IO ()
ensureIOManagerIsRunning = return ()
ioManagerCapabilitiesChanged = return ()
interruptIOManager = return ()

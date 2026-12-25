-- GHC.Conc.Sync (base): GHC.Conc's threads and STM.
module GHC.Conc.Sync (module GHC.Conc, modifyMVar_) where

import GHC.Conc hiding (registerDelay, threadDelay, threadWaitRead, threadWaitWrite,
                        threadWaitReadSTM, threadWaitWriteSTM, closeFdWith)
import Control.Concurrent.MVar (modifyMVar_)

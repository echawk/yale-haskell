-- fail of a program's own monad, through each transformer
module Main where
import Control.Monad.Trans.Cont
import Control.Monad.Trans.Identity
import Control.Monad.Trans.Maybe
import Control.Monad.Trans.Accum
import Control.Monad.Trans.Select
import qualified Control.Monad.Trans.Writer.CPS as WC
import qualified Control.Monad.Trans.Writer.Lazy as WL
import qualified Control.Monad.Trans.RWS.CPS as RC
import qualified Control.Monad.Trans.RWS.Lazy as RL
import qualified Control.Monad.Trans.State.Lazy as SL
import Data.Monoid
import Data.Functor.Reverse
import Text.ParserCombinators.ReadP
import Text.ParserCombinators.ReadPrec (readPrec_to_S, lift)
newtype G a = G (Either [String] a) deriving Show
instance Functor G where { fmap f (G a) = G (fmap f a) }
instance Applicative G where { pure = G . Right; G f <*> G x = G (f <*> x) }
instance Monad G where { G (Left e) >>= _ = G (Left e); G (Right a) >>= f = f a }
instance MonadFail G where fail e = G (Left [e])
main = do
  print (runIdentityT (fail "i") :: G Int)
  print (runMaybeT (fail "m") :: G (Maybe Int))
  print (evalContT (fail "c") :: G Int)
  print (runAccumT (fail "a") "x" :: G (Int, String))
  print (runSelectT (fail "s") return :: G Int)
  print (WC.runWriterT (fail "w") :: G (Int, String))
  print (WL.runWriterT (fail "wl") :: G (Int, String))
  print (RC.runRWST (fail "r") 'a' 'b' :: G (Int, Char, String))
  print (RL.runRWST (fail "rl") 'a' 'b' :: G (Int, Char, String))
  print (getAp (fail "ap") :: G Int)
  print (getAlt (Alt (fail "alt")) :: G Int)
  print (getReverse (fail "rev") :: G Int)
  print (readP_to_S (fail "x" +++ return 3 :: ReadP Int) "")

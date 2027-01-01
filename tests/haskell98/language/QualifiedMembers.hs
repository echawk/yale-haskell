-- The members of a class or type exported by a qualified name (Q.C(m)),
-- which are in scope only qualified.
module QualifiedMembers (L.IsString(fromString), Q.Maybe(Just), Q.Functor(fmap, (<$)), E.ExitCode(ExitFailure), D(MkD)) where
import qualified Data.String as L
import qualified System.Exit as E
import qualified Prelude as Q
data D = MkD Q.Int | ND

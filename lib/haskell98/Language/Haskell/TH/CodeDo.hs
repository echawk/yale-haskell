-- Language.Haskell.TH.CodeDo (template-haskell): (>>=) for a QualifiedDo
-- block that ends in typed code.
module Language.Haskell.TH.CodeDo ((>>=), (>>)) where

import Prelude (Monad)
import Language.Haskell.TH.Syntax

(>>=) :: Monad m => m a -> (a -> Code m b) -> Code m b
(>>=) = bindCode

(>>) :: Monad m => m a -> Code m b -> Code m b
(>>) = bindCode_

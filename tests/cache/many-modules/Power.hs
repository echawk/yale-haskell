{-# LANGUAGE TemplateHaskell #-}
module Power where
import C
import Language.Haskell.TH

power :: Int -> Q Exp
power n | n < c - c = error "negative"
power 0 = [| const 1 |]
power n = [| \v -> v * $(power (n - 1)) v |]

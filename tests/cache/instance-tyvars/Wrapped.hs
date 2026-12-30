module Wrapped where
import Arr

newtype W1 a b c = W1 { unW1 :: a b c }

instance Arr a => Ap (W1 a b) where
  pu x = W1 (ar (const x))
  li2 f (W1 u) (W1 v) = W1 (both u v >+> ar (uncurry f))

newtype W2 a b c = W2 { unW2 :: a b c }

instance Arr a => Ap (W2 a b) where
  pu x = W2 (ar (const x))
  li2 f (W2 u) (W2 v) = W2 (both u v >+> ar (uncurry f))

newtype W3 a b c = W3 { unW3 :: a b c }

instance Arr a => Ap (W3 a b) where
  pu x = W3 (ar (const x))
  li2 f (W3 u) (W3 v) = W3 (both u v >+> ar (uncurry f))

newtype W4 a b c = W4 { unW4 :: a b c }

instance Arr a => Ap (W4 a b) where
  pu x = W4 (ar (const x))
  li2 f (W4 u) (W4 v) = W4 (both u v >+> ar (uncurry f))

newtype W5 a b c = W5 { unW5 :: a b c }

instance Arr a => Ap (W5 a b) where
  pu x = W5 (ar (const x))
  li2 f (W5 u) (W5 v) = W5 (both u v >+> ar (uncurry f))

newtype W6 a b c = W6 { unW6 :: a b c }

instance Arr a => Ap (W6 a b) where
  pu x = W6 (ar (const x))
  li2 f (W6 u) (W6 v) = W6 (both u v >+> ar (uncurry f))

newtype W7 a b c = W7 { unW7 :: a b c }

instance Arr a => Ap (W7 a b) where
  pu x = W7 (ar (const x))
  li2 f (W7 u) (W7 v) = W7 (both u v >+> ar (uncurry f))

newtype W8 a b c = W8 { unW8 :: a b c }

instance Arr a => Ap (W8 a b) where
  pu x = W8 (ar (const x))
  li2 f (W8 u) (W8 v) = W8 (both u v >+> ar (uncurry f))

newtype W9 a b c = W9 { unW9 :: a b c }

instance Arr a => Ap (W9 a b) where
  pu x = W9 (ar (const x))
  li2 f (W9 u) (W9 v) = W9 (both u v >+> ar (uncurry f))

newtype W10 a b c = W10 { unW10 :: a b c }

instance Arr a => Ap (W10 a b) where
  pu x = W10 (ar (const x))
  li2 f (W10 u) (W10 v) = W10 (both u v >+> ar (uncurry f))

newtype W11 a b c = W11 { unW11 :: a b c }

instance Arr a => Ap (W11 a b) where
  pu x = W11 (ar (const x))
  li2 f (W11 u) (W11 v) = W11 (both u v >+> ar (uncurry f))

newtype W12 a b c = W12 { unW12 :: a b c }

instance Arr a => Ap (W12 a b) where
  pu x = W12 (ar (const x))
  li2 f (W12 u) (W12 v) = W12 (both u v >+> ar (uncurry f))


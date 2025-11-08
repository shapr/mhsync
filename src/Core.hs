module Core where

import HashRope

{-
  fingertree holds bytestring values at the leaves
  the measure is:
  - length of the subtree
  - SL2 hash
  - offset from start
  - offset from end
  start by stealing mango's hashrope
-}

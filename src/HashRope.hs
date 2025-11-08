{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE DeriveGeneric #-}
{-# LANGUAGE DerivingStrategies #-}
{-# LANGUAGE GeneralizedNewtypeDeriving #-}
{-# LANGUAGE MultiParamTypeClasses #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE TypeFamilies #-}

module HashRope where

import Data.ByteString (ByteString)
import Data.FingerTree (FingerTree, Measured (measure))
import qualified Data.FingerTree as FingerTree
import Data.Hash.SL2 (Hash, hash)
import qualified Data.List as List
import GHC.Generics (Generic)
import GHC.IsList (IsList)
import qualified GHC.IsList as IsList

{-
  fingertree holds bytestring values at the leaves
  the measure is:
  - length of the subtree
  - SL2 hash
  - offset from start
  - offset from end
  start by stealing mango's hashrope
-}

data HashRopeMeasure = MkHashRopeMeasure
    { measureLength :: {-# UNPACK #-} !Int
    , measureHash :: {-# UNPACK #-} !Hash
    }
    deriving stock (Eq, Ord, Show, Generic)

newtype HashRopeNode = MkHashRopeNode {payload :: ByteString}
    deriving stock (Eq, Ord, Show)

instance Semigroup HashRopeMeasure where
    a <> b = MkHashRopeMeasure{measureLength = measureLength a + measureLength b, measureHash = measureHash a <> measureHash b}

instance Monoid HashRopeMeasure where
    mempty = MkHashRopeMeasure{measureLength = 0, measureHash = mempty}

instance Measured HashRopeMeasure HashRopeNode where
    measure node = MkHashRopeMeasure{measureLength = 1, measureHash = hash $ payload node}

newtype HashRope = MkHashRope {unHashRope :: FingerTree HashRopeMeasure HashRopeNode}
    deriving stock (Show, Generic)
    deriving newtype (Measured HashRopeMeasure, Semigroup, Monoid)

-- | we also need to check the equality of lengths since @[""] == ([] :: 'HashRope')@
instance Eq HashRope where
    {-# INLINE (==) #-}
    r1 == r2 =
        let mr1 = measure r1; mr2 = measure r2
         in mr1.measureLength == mr2.measureLength
                && mr1.measureHash == mr2.measureHash

-- | this instance exists just for convenience of use with ordered containers
instance Ord HashRope where
    {-# INLINE compare #-}
    r1 `compare` r2 =
        let mr1 = measure r1; mr2 = measure r2
         in case (measureLength mr1) `compare` (measureLength mr2) of
                EQ -> (measureHash mr1) `compare` (measureHash mr2)
                uneq -> uneq

-- | /O(1)/ get the length of a hashrope
length :: HashRope -> Int
length r = measureLength (measure r)
{-# INLINE length #-}

fromList :: [ByteString] -> HashRope
fromList l = MkHashRope (foldMap (FingerTree.singleton . MkHashRopeNode) l)

-- | the the sequence of all components
fold :: HashRope -> ByteString
fold = foldMap payload . unHashRope

-- | get a list of all components
toList :: HashRope -> [ByteString]
toList = foldMap (List.singleton . payload) . unHashRope

instance IsList HashRope where
    type Item HashRope = ByteString
    fromList = HashRope.fromList
    toList = HashRope.toList

-- >>> HashRope.splitAt 1 ["a", "b", "c"]
-- (MkHashRope {unHashRope = fromList [MkHashRopeNode {payload = "a"}]},MkHashRope {unHashRope = fromList [MkHashRopeNode {payload = "b"},MkHashRopeNode {payload = "c"}]})
splitAt :: Int -> HashRope -> (HashRope, HashRope)
splitAt i rope =
    let (!l, !r) = FingerTree.split (\m -> i < measureLength m) $ unHashRope rope
     in (MkHashRope l, MkHashRope r)
{-# INLINEABLE splitAt #-}

take :: Int -> HashRope -> HashRope
take i = fst . HashRope.splitAt i

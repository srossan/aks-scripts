#!/bin/bash

list=`flux get ks | grep failed | awk '{print $1}'`

for item in $list
do
  echo "item: $item"
  flux reconcile ks $item
done

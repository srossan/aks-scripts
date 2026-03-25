#!/bin/bash

list=`flux get hr -A | grep "not ready" | awk '{print $2","$1}'`

for item in $list
do
  hr=`echo $item  | cut -d"," -f1`
  ns=`echo $item  | cut -d"," -f2`
  flux reconcile hr $hr -n $ns
done

#!/bin/bash

if [[ $1 == "" ]]; 
then
  echo "usage: $0 namespace"
  exit 1
fi

ns=$1
checking_ns=`kubectl get ns | grep $ns`
if [[ $? != 0 ]];
then
  echo "non valid namespace"
  exit 1
fi

if [[ $ns == "default" ]];
then
  echo "default namespace cleanup"
  kubectl delete rs `kubectl get all -n default | grep replicaset | cut -d "/" -f2 | awk '{print $1}'`
else
  echo "$ns namespace cleanup"
  kubectl get rs -n $ns  | awk '{if ($2 + $3 + $4 == 0) print $1}' | grep -v NAME | xargs kubectl delete rs -n $ns
fi



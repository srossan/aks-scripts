#!/bin/bash

# flux reconcile hr
# Collecting any hr not being ready
list=`flux get hr -A | grep "not ready" | awk '{print $1","$2}'`

# Testing is $list has content
if [[ ! -z "$list" ]]; then
  echo "flux reconcile hr in progress...."
  echo "Check Deployment Health dashboard for updates"

  # Let's reconcile
  for item in $list
  do
    ns=`echo $item | cut -d"," -f1`
    hr=`echo $item | cut -d "," -f2`

    flux reconcile hr $hr -n $ns
  done
fi

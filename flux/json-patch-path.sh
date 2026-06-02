#!/bin/bash

# This script is to help to write JSON patch file used in Flux
# It will generate a listing of all lines of a given file
# in the syntax we use to add, remove, replace items for Flux and AKS

if [[ $1 == "" ]];
then
  echo "argument is missing..."
  echo "Usage: $0 release.yaml"
  exit 1
fi

# Requires yq v4 and jq
yq -o=json '.' $1 \
| jq -r '
  paths(scalars)
  | "/" + (
      map(
        # indices are numbers; keys must be escaped per RFC6901
        if type == "number" then tostring
        else tostring | gsub("~"; "~0") | gsub("/"; "~1")
        end
      ) | join("/")
    )'

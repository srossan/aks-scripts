#!/bin/bash

PATH=${PATH}:/usr/local/bin

# How to use this script
usage() {

  if [[ $1 == "" && $2 == "" && $3 == "" ]]; then
    echo "Usage is: $0 target region env"
    echo "Where target is [ main | rancher | spoke ]"
    echo "Where region is [ central | north | south ]"
    echo "Where env is [ dev | preprod | prod ], if target is main or rancher, no need to supply a value for env"
    exit 1
  fi

  if [[ $1 == "" ]]; then
    echo "Usage is: $0 target region env"
    echo "Where target is [ main | rancher | spoke ]"
    exit 1
  fi

  if [[ $2 == "" ]]; then
    echo "Usage is: $0 target region env"
    echo "Where region is [ central | north | south ]"
    exit 1
  fi

  if [[ $1 == "spoke" && $3 == "" ]]; then
    echo "Usage is: $0 target region env"
    echo "Where env is [ dev | preprod | prod ], if target is main or rancher, no need to supply a value for env"
    exit 1
  fi
  echo ""
}

# Let's connect to Futurization subscription
login() {
  clear
  az login -o none
  az account set --subscription "Futurization"
  cloud="az"
  today=`date +%m%d`
  k8s_version="1.27.9"
}

# Setup target (rancher, hub or spoke)
setup-target(){
  target=$1
  # Testing target
  case $target in

    main) suffix="hb"
      rg_suffixname="Hub-RG"
      prefix_cluster="main-aks"
      node_count=3
      env="cnmain"
      instance_type="Standard_D4s_v4"
      ;;

    rancher) suffix="hb"
      rg_suffixname="Hub-RG"
      prefix_cluster="rancher-aks"
      node_count=2
      env="cnrchr"
      instance_type="Standard_D4s_v4"
      ;;

    spoke) rg_name="Spoke"
      prefix_cluster="microsvcs-aks"
      node_count=3
      instance_type="Standard_E8s_v4"
      ;;

    *) echo "wrong selection"
      exit 1
      ;;

  esac
}

# Set up the region in Azure
setup-region() {
  region=$2
  # Testing Region
  case $region in

    central) reg="cl"
      regrg="CL"
      regtag="Central US"
      ;;

    north) reg="nc"
      regrg="NC"
      regtag="North Central US"
      ;;

    south) reg="sc"
      regrg="SC"
      regtag="South Central US"
      ;;

    *) echo "wrong environment"
      exit 1
      ;;

  esac
}

# Setup the environment (dev, preprod or prod)
setup-environment() {
  environment=$3
  # Testing Environment
  case $environment in

    dev) suffix="dv"
      envtag="Dev"
      if [[ $1 == "spoke" ]]; then
        rg_suffixname="Spoke-Dev-RG"
      fi
      env="cndv"
      ;;

    preprod) suffix="ps"
      envtag="PreProd"
      if [[ $1 == "spoke" ]]; then
        rg_suffixname="Spoke-PreProd-RG"
      fi
      env="cnps"
      ;;

    prod) suffix="pd"
      envtag="Prod"
      if [[ $1 == "spoke" ]]; then
        rg_suffixname="Spoke-Prod-RG"
      fi
      env="cnpd"
      ;;

  esac
}


# Managing the central exceptions
central-testing(){
  # Fixing node instance and count for Central Dev Spoke
  if [[ $prefix_cluster-$suffix$cloud$reg == "microsvcs-aks-dvazcl" ]]; then
    node_count=3
    instance_type="Standard_D4s_v4"
  fi

  # Testing for non-existent spokes (Central), preprod
  if [[ $prefix_cluster-$suffix$cloud$reg == "microsvcs-aks-psazcl" ]]; then
    echo ""
    echo $prefix_cluster-$suffix$cloud$reg
    echo "Error! There is no such cluster in Central"
    echo ""
    exit 1
  fi

  # Same as above but for prod
  if [[ $prefix_cluster-$suffix$cloud$reg == "microsvcs-aks-pdazcl" ]]; then
    echo ""
    echo $prefix_cluster-$suffix$cloud$reg
    echo "Error! There is no such cluster in Central"
    echo ""
    exit 1
  fi
}

# Build summary
summary() {
# Summary
  echo "Summary"
  echo "======="
  echo "region: "$regtag
  echo "resource-group: "$regrg-$rg_suffixname
  echo "cluster name: "$prefix_cluster-$suffix$cloud$reg
  echo "nodepool name: " $reg$env$today
  echo "node-count: "$node_count
  echo "instance-type: "$instance_type
  echo "kubernetes version: "$k8s_version
  sleep 20
}

# Let's create the desired nodepool
nodepool-creation() {
  az aks nodepool add \
     --resource-group "$regrg-$rg_suffixname" \
     --cluster-name "$prefix_cluster-$suffix$cloud$reg" \
     --name "$reg$env$today" \
     --node-count $node_count \
     --node-vm-size $instance_type \
     --kubernetes-version $k8s_version \
     --max-pods 100 \
     --priority Regular \
     --mode System \
     --tags CloudProvider="Azure" Environment="$envtag" Region="$regtag" AccountingUnit="engineering"
}

teams-notification(){
  if [[ $? == 0 ]];
  then
    ./futurization-infra-post.sh "AKS-maintenance" "Creation of a new nodepool, $reg$env$today, running $k8s_version  within the $prefix_cluster-$suffix$cloud$reg has been completed"
  fi
}


# Calling for the functions
usage $1 $2 $3
login
setup-target $1 $2 $3
setup-region $1 $2 $3
setup-environment $1 $2 $3
central-testing
summary $1 $2 $3
nodepool-creation
teams-notification

#!/bin/bash

today=`date +%m%d`
ipnodes=`kubectl get nodes -o wide | grep -v $today | grep -v NAME | awk '{print $6}'`
nodes=`kubectl get nodes -o wide | grep -v $today | grep -v NAME | awk '{print $1}'` 
revnodes=`echo $nodes | sed 's/ /,/g'`
oldnode=`echo $nodes | uniq | cut -d"-" -f2` 
olddate=`echo ${oldnode: -4}`

cordon() {
  # Determine the location and cluster
  echo ""
  echo "Starting cordon of all nodes..."
  echo "---"
  for node in $nodes
  do
    echo ""
    echo "Following node will be cordon "$node
    echo "---"
    kubectl cordon $node
  done
}

redeploy() {
  # Get list of all deployments on this cluster, except kube-system
  listd=`kubectl get deploy -A | grep -v kube-system | awk '{print $2,$1}' | sed 's/ /,/g' | grep -v "NAME"`
 
  for item in $listd
  do
    deploy=`echo $item | cut -d',' -f1`
    ns=`echo $item | cut -d',' -f2`
    echo ""
    echo "Re-Deployment: "$deploy
    echo "---"
    kubectl rollout restart deploy $deploy -n $ns
  done

  # Let's wait a bit before next step
  echo "let's wait for 5 min - giving time for all services to be redeployed"
  sleep 60
  
  # flux reconcile hr
  # Collecting any hr not being ready
  list=`flux get hr -A | grep "not ready" | awk '{print $1","$2}'`

  # Testing is $list has content
  if [[ ! -z "$list" ]]; then
    echo "flux reconcile hr in progress...." 

    # Let's reconcile
    for item in $list
    do
      ns=`echo $item | cut -d"," -f1`
      hr=`echo $item | cut -d "," -f2`

      flux reconcile hr $hr -n $ns
    done
  fi

  # Resuming wait
  sleep 240
}

drain() {
  reverse=`echo $ipnodes | awk '{s=$1;$1=$NF;$NF=s}1'`
  count=`echo $ipnodes | wc -w`

  # Determine the location and cluster
  for item in $reverse
  do
    region=`echo $item | cut -d"." -f2`
    env=`echo $item | cut -d"." -f3`
    rnode=`echo $revnodes | awk '{s=$1;$1=$NF;$NF=s}1' | cut -d"," -f$count`

    case $env in
    40 | 41 | 42 | 43) export envname="main-aks-hb"
      export rg="-Hub-RG"
      case $region in
      6) export reg="NC"
        export regname="aznc"
        export pool="nccnmain"
        ;;
      24) export reg="CL"
        export regname="azcl"
        export pool="clcnmain"
        ;;
      38) export reg="SC"
        export regname="azsc"
        export pool="sccnmain"
        ;;
      esac
      ;;
    44 | 45 | 46 | 47) export envname="rancher-aks-hb"
      export rg="-Hub-RG"
      case $region in
      6) export reg="NC"
        export regname="aznc"
        export pool="nccnrchr"
        ;;
      24) export reg="CL"
        export regname="azcl"
        export pool="clcnrchr"
        ;;
      38) export reg="SC"
        export regname="azsc"
        export pool="sccnrchr"
        ;;
      esac
      ;;
    52 | 53 | 54 | 55) export envname="microsvcs-aks-dv"
      export rg="-Spoke-Dev-RG"
      case $region in
      6) export reg="NC"
        export regname="aznc"
        export pool="nccndv"
        ;;
      24) export reg="CL"
        export regname="azcl"
        export pool="clcndv"
        ;;
      38) export reg="SC"
        export regname="azsc"
        export pool="sccndv"
        ;;
      esac
      ;;
    68 | 69 | 70 | 71) export envname="microsvcs-aks-ps"
      export rg="-Spoke-PreProd-RG"
      case $region in
      6) export reg="NC"
        export regname="aznc"
        export pool="nccnps"
        ;;
      38) export reg="SC"
        export regname="azsc"
        export pool="sccnps"
        ;;
      esac
      ;;
    84 | 85 | 86 | 87) export envname="microsvcs-aks-pd"
      export rg="-Spoke-Prod-RG"
      case $region in
      6) export reg="NC"
        export regname="aznc"
        export pool="nccnpd"
        ;;
      38) export reg="SC"
        export regname="azsc"
        export pool="sccnpd"
        ;;
      esac
      ;;
    esac

    # Constructing variables for next phase
    export resgroup=$reg$rg
    export cluster=$envname$regname
    export nodepool=$pool$olddate

    # Draining the last node of the old pool
    echo ""
    echo "Draining "$rnode
    echo "---"
    /usr/bin/kubectl drain $rnode --ignore-daemonsets --delete-emptydir-data

    # Decreasing the count
    ((count--))

    # Removing old nodes
    if [[ $count -ge 1 ]]; then
      echo ""
      echo "Deleting "$rnode
      echo "---"
      /usr/bin/az aks scale --resource-group $resgroup --name $cluster --node-count $count --nodepool $nodepool
    else
      # Deleting old nodepool as there is only 1 node left
      echo ""
      echo "Removing nodepool "$nodepool
      echo "---"
      /usr/bin/az aks nodepool delete --resource-group $resgroup --cluster-name $cluster --name $nodepool
    fi

  done
}
      
  

# Functions call
cordon
redeploy
drain

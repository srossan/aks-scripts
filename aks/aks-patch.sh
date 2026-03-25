#!/bin/bash

today=`date +%m%d`
liste=`kubectl get nodes -o wide | grep $today | awk '{print $6}'`
user=`whoami | cut -d"@" -f1`

usage(){
  if [[ $1 == "" ]]; then
    echo "usage: $0 'API Secret Server token'"
    exit 1
  fi
}

setup(){
  # Activate Python venv
  source /usr/local/venv/bin/activate

  # Determine the location and cluster
  for item in $liste
  do
    region=`echo $item | cut -d"." -f2`
    env=`echo $item | cut -d"." -f3`

    case $env in
    40 | 41 | 42 | 43) export envname="main-aks-hb"
      case $region in
      6) secretid="7303"
        regname="aznc"
        ;;
      24) secretid="7302"
        regname="azcl"
        ;;
      38) secretid="7304"
        regname="azsc"
        ;;
      esac 
      ;; 
    44 | 45 | 46 | 47) export envname="rancher-aks-hb"
      case $region in
      6) secretid="7314"
        regname="aznc"
        ;;
      24) secretid="7313"
        regname="azcl"
        ;;
      38) secretid="7315"
        regname="azsc"
        ;;
      esac
      ;; 
    52 | 53 | 54 | 55) export envname="microsvcs-aks-dv"
      case $region in
      6) secretid="7307"
        regname="aznc"
        ;;
      24) secretid="7306"
        regname="azcl"
        ;;
      38) secretid="7308"
        regname="azsc"
        ;;
      esac
      ;; 
    68 | 69 | 70 | 71) export envname="microsvcs-aks-ps"
      case $region in
      6) secretid="7311"
        regname="aznc"
        ;;
      38) secretid="7312"
        regname="azsc"
        ;;
      esac
      ;; 
    84 | 85 | 86 | 87) export envname="microsvcs-aks-pd"
      case $region in
      6) secretid="7309"
        regname="aznc"
        ;;
      38) secretid="7310"
        regname="azsc"
        ;;
      esac
      ;; 
    esac

    # Retrieving SSH passphrase for the current AKS cluster
    pass=`/usr/local/bin/tss-creds.py -s $secretid -t $1 | cut -d"," -f2`
    
    # building up cluster name
    cluster=$envname$regname

    # setting up SSH passphrase with no interaction
    { sleep .1; echo $pass; } | script -q /dev/null -c "ssh-add ~/.ssh/ssh-key-$cluster"

    # Removing AKS Node IP address from known hosts file (removing old entry)
    /usr/bin/ssh-keygen -f "/home/$user/.ssh/known_hosts" -R "$item"  

    # Adding IP of the new AKS node to known hosts file
    /usr/bin/ssh-keyscan -H $item >> ~/.ssh/known_hosts
  done
}

main(){
  for item in $liste
  do
    # Copying aks-setup directories/files
    /usr/bin/scp -pr aks-setup azureuser@${item}:~/

    # Executing aks-setup on new node + reboot
    /usr/bin/ssh azureuser@$item "cd aks-setup ; /usr/bin/sudo ./setup.sh && /usr/bin/sudo reboot"
    #/usr/bin/ssh azureuser@$item "cd aks-setup ; /usr/bin/sudo ./setup.sh"

  done
}

# Functions call
usage $1
setup $1
main

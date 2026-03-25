#!/bin/bash

if [[ -f /etc/chrony/chrony.conf ]];
then
  /bin/systemctl stop chrony.service
else
  /usr/bin/apt install chrony -y
fi
/bin/cp custom_ntp.conf /etc/chrony/chrony.conf
/bin/systemctl enable chrony
/bin/systemctl start chrony

# Checking if chrony is working correctly
/usr/bin/chronyc tracking
/usr/bin/chronyc sources

#!/bin/bash
/usr/bin/install -m 755 update.sh /usr/local/bin/update.sh
/usr/local/bin/update.sh


cd chrony
./install.sh
cd ..

# Security Fixes
sysctl -w kernel.unprivileged_userns_clone=0
chmod 755 /usr/bin/pkexec
chown root /usr/bin/pkexec

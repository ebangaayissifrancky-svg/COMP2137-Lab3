#!/bin/bash

VERBOSE=0
REMOTE_OPTS=""

# Parse optional -verbose
if [[ "$1" == "-verbose" ]]; then
    VERBOSE=1
    REMOTE_OPTS="-verbose"
fi

# Function for verbose local output
function echov() {
    if [ "$VERBOSE" -eq 1 ]; then
        echo "$@"
    fi
}

# --------------------------------------------------
# Copy config script to server1
# --------------------------------------------------
echov "Copying configure-host.sh to server1-mgmt..."
scp configure-host.sh remoteadmin@server1-mgmt:/root || {
    echo "ERROR: scp to server1 failed"
    exit 1
}

# Run it on server1
echov "Configuring server1 (loghost)..."
ssh remoteadmin@server1-mgmt -- /root/configure-host.sh $REMOTE_OPTS \
    -name loghost \
    -ip 192.168.16.3 \
    -hostentry webhost 192.168.16.4

# --------------------------------------------------
# Copy to server2
# --------------------------------------------------
echov "Copying configure-host.sh to server2-mgmt..."
scp configure-host.sh remoteadmin@server2-mgmt:/root || {
    echo "ERROR: scp to server2 failed"
    exit 1
}

# Run it on server2
echov "Configuring server2 (webhost)..."
ssh remoteadmin@server2-mgmt -- /root/configure-host.sh $REMOTE_OPTS \
    -name webhost \
    -ip 192.168.16.4 \
    -hostentry loghost 192.168.16.3

# --------------------------------------------------
# Update local machine (desktop VM)
# --------------------------------------------------
echov "Updating local /etc/hosts..."
./configure-host.sh $REMOTE_OPTS -hostentry loghost 192.168.16.3
./configure-host.sh $REMOTE_OPTS -hostentry webhost 192.168.16.4

echov "Lab 3 complete."
exit 0

#!/bin/bash

# --------------------------------------------------
# Ignore termination signals
# --------------------------------------------------
trap "" TERM HUP INT

VERBOSE=0
NEWNAME=""
NEWIP=""
HOSTENTRY_NAME=""
HOSTENTRY_IP=""

# --------------------------------------------------
# Verbose helper
# --------------------------------------------------
function echov() {
    if [ "$VERBOSE" -eq 1 ]; then
        echo "$@"
    fi
}

# --------------------------------------------------
# Parse arguments
# --------------------------------------------------
while [[ $# -gt 0 ]]; do
    case "$1" in
        -verbose)
            VERBOSE=1
            shift
            ;;
        -name)
            NEWNAME="$2"
            shift 2
            ;;
        -ip)
            NEWIP="$2"
            shift 2
            ;;
        -hostentry)
            HOSTENTRY_NAME="$2"
            HOSTENTRY_IP="$3"
            shift 3
            ;;
        *)
            echo "Unknown option: $1" >&2
            exit 1
            ;;
    esac
done

# --------------------------------------------------
# 1. Handle hostname changes
# --------------------------------------------------
if [[ -n "$NEWNAME" ]]; then
    CURRENT_NAME=$(hostname)

    if [[ "$CURRENT_NAME" == "$NEWNAME" ]]; then
        echov "Hostname already set to $NEWNAME"
    else
        echov "Changing hostname from $CURRENT_NAME to $NEWNAME"

        # Update /etc/hostname
        echo "$NEWNAME" > /etc/hostname || { echo "Failed to update /etc/hostname"; exit 1; }

        # Update running hostname
        hostnamectl set-hostname "$NEWNAME"

        # Update /etc/hosts entry, remove old hostname entry first
        sed -i "/$CURRENT_NAME/d" /etc/hosts
        if ! grep -q "$NEWNAME" /etc/hosts; then
            echo "127.0.1.1   $NEWNAME" >> /etc/hosts
        fi

        logger "configure-host.sh: hostname changed from $CURRENT_NAME to $NEWNAME"
    fi
fi

# --------------------------------------------------
# 2. Handle IP address changes
# --------------------------------------------------
if [[ -n "$NEWIP" ]]; then
    NETPLAN_FILE="/etc/netplan/50-cloud-init.yaml"

    if [[ ! -f "$NETPLAN_FILE" ]]; then
        echo "Netplan file not found: $NETPLAN_FILE" >&2
        exit 1
    fi

    CURRENT_IP=$(grep "addresses:" -A1 "$NETPLAN_FILE" | grep -oE "[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+")

    if [[ "$CURRENT_IP" == "$NEWIP" ]]; then
        echov "IP address already set to $NEWIP"
    else
        echov "Changing IP from $CURRENT_IP to $NEWIP"

        # Update netplan file
        sed -i "s/$CURRENT_IP/$NEWIP/" "$NETPLAN_FILE"

        # Apply netplan
        netplan apply || { echo "Failed to apply netplan"; exit 1; }

        # Update /etc/hosts
        sed -i "/$HOSTNAME/d" /etc/hosts
        echo "$NEWIP   $HOSTNAME" >> /etc/hosts

        logger "configure-host.sh: IP changed from $CURRENT_IP to $NEWIP"
    fi
fi

# --------------------------------------------------
# 3. Handle hostentry additions
# --------------------------------------------------
if [[ -n "$HOSTENTRY_NAME" && -n "$HOSTENTRY_IP" ]]; then
    if grep -q "$HOSTENTRY_NAME" /etc/hosts; then
        echov "/etc/hosts already contains entry for $HOSTENTRY_NAME"
    else
        echov "Adding host entry: $HOSTENTRY_NAME $HOSTENTRY_IP"
        echo "$HOSTENTRY_IP   $HOSTENTRY_NAME" >> /etc/hosts
        logger "configure-host.sh: added host entry $HOSTENTRY_NAME $HOSTENTRY_IP"
    fi
fi

exit 0


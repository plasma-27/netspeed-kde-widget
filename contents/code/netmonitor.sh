#!/bin/bash

# Network Speed Monitor Script
# Outputs: interface|download_bytes|upload_bytes|rx_total|tx_total

get_active_interface() {
    # Try to find the default route interface
    local iface=$(ip route | grep '^default' | awk '{print $5}' | head -n1)
    
    # If no default route, find first non-loopback interface with carrier
    if [ -z "$iface" ]; then
        for if_path in /sys/class/net/*; do
            if_name=$(basename "$if_path")
            if [ "$if_name" != "lo" ] && [ -f "$if_path/carrier" ]; then
                carrier=$(cat "$if_path/carrier" 2>/dev/null)
                if [ "$carrier" = "1" ]; then
                    iface="$if_name"
                    break
                fi
            fi
        done
    fi
    
    echo "$iface"
}

INTERFACE=$(get_active_interface)

if [ -z "$INTERFACE" ]; then
    echo "none|0|0|0|0"
    exit 0
fi

# Read current stats
RX_FILE="/sys/class/net/$INTERFACE/statistics/rx_bytes"
TX_FILE="/sys/class/net/$INTERFACE/statistics/tx_bytes"

if [ ! -f "$RX_FILE" ] || [ ! -f "$TX_FILE" ]; then
    echo "none|0|0|0|0"
    exit 0
fi

RX_BYTES=$(cat "$RX_FILE" 2>/dev/null || echo "0")
TX_BYTES=$(cat "$TX_FILE" 2>/dev/null || echo "0")

# Get current time
CURRENT_TIME=$(date +%s%N)

# Use a fixed cache file name
CACHE_FILE="/tmp/netspeed_widget_${INTERFACE}"

RX_SPEED=0
TX_SPEED=0

if [ -f "$CACHE_FILE" ]; then
    read PREV_TIME PREV_RX PREV_TX < "$CACHE_FILE"
    
    # Calculate time difference in nanoseconds, then convert to seconds
    TIME_DIFF_NS=$((CURRENT_TIME - PREV_TIME))
    TIME_DIFF=$(echo "scale=6; $TIME_DIFF_NS / 1000000000" | bc)
    
    # Calculate speed if time diff is at least 0.05 seconds
    TIME_CHECK=$(echo "$TIME_DIFF > 0.05" | bc)
    if [ "$TIME_CHECK" = "1" ]; then
        RX_DIFF=$((RX_BYTES - PREV_RX))
        TX_DIFF=$((TX_BYTES - PREV_TX))
        
        # Only calculate if we have valid diffs
        if [ $RX_DIFF -ge 0 ] && [ $TX_DIFF -ge 0 ]; then
            RX_SPEED=$(echo "scale=0; $RX_DIFF / $TIME_DIFF" | bc)
            TX_SPEED=$(echo "scale=0; $TX_DIFF / $TIME_DIFF" | bc)
            
            # Remove any negative values
            RX_SPEED=${RX_SPEED#-}
            TX_SPEED=${TX_SPEED#-}
        fi
    fi
fi

# Save current stats for next iteration
echo "$CURRENT_TIME $RX_BYTES $TX_BYTES" > "$CACHE_FILE"

# Remove decimal points if present
RX_SPEED=${RX_SPEED%.*}
TX_SPEED=${TX_SPEED%.*}

# Default to 0 if empty
RX_SPEED=${RX_SPEED:-0}
TX_SPEED=${TX_SPEED:-0}

# Output: interface|download_speed|upload_speed|total_rx|total_tx
echo "$INTERFACE|$RX_SPEED|$TX_SPEED|$RX_BYTES|$TX_BYTES"

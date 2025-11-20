#!/bin/bash

echo "[+] Freeing memory after shutting off KVM/QEMU VMs..."

############################################
# 1. Stop leftover QEMU processes
############################################
echo "[+] Checking for leftover QEMU processes..."
PIDS=$(pgrep -f qemu-system)

if [ -n "$PIDS" ]; then
    echo "[+] Killing leftover QEMU processes: $PIDS"
    sudo kill -9 $PIDS
else
    echo "[-] No orphaned QEMU processes found."
fi


############################################
# 2. Restart libvirtd to flush resources
############################################
echo "[+] Restarting libvirtd..."
sudo systemctl restart libvirtd


############################################
# 3. Reset hugepages if any are stuck
############################################
HP_TOTAL=$(grep HugePages_Total /proc/meminfo | awk '{print $2}')

if [ "$HP_TOTAL" -gt 0 ]; then
    echo "[+] Resetting hugepages (currently: $HP_TOTAL pages)..."
    echo 0 | sudo tee /proc/sys/vm/nr_hugepages > /dev/null
else
    echo "[-] No hugepages allocated."
fi


############################################
# 4. Drop filesystem caches (safe)
############################################
echo "[+] Dropping filesystem caches..."
sudo sync
echo 3 | sudo tee /proc/sys/vm/drop_caches > /dev/null


############################################
# 5. Show updated memory stats
############################################
echo "[+] Memory after cleanup:"
free -h

echo "[+] Done!"

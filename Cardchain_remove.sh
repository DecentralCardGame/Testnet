#!/bin/bash -i
set -euo pipefail

NODE_HOME="${NODE_HOME:-$HOME/.cardchain-testnet15}"

echo "This stops cosmovisor.service and deletes the cardtestnet-15 node directory:"
echo "  $NODE_HOME"
echo "That directory contains this node's priv_validator_key.json. Back it up first if you run a validator."
echo "Wallet keyrings in other directories (e.g. $HOME/.cardchaind) are NOT touched."
read -p "Continue (y)? " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
	exit 1
fi

echo "Stopping/Removing service"
sudo systemctl stop cosmovisor.service || true
sudo systemctl disable cosmovisor.service || true
sudo rm -f /etc/systemd/system/cosmovisor.service
sudo systemctl daemon-reload

echo "Deleting $NODE_HOME"
rm -r "$NODE_HOME"

echo "The cardchaind binary in $HOME/go/bin was kept."

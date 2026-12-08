#!/bin/bash -i
set -euo pipefail

CHAIN_ID=cardtestnet-15
RELEASE_URL='https://github.com/DecentralCardGame/Cardchain/releases/download/v0.19.0-rc2'
BINARY_SHA256='23b52152b7f2645d774263d485b517eeedb7e828beaa612cc4d5545184cb1d25'
GENESIS_SHA256='45ee3da72e1c1b256ef1dc821587acdb8e88e159f6e927ebc52ab064f4cedfaf'
PEERS='6755d28bfae049f260da2c390063736953f4af83@152.53.103.89:32056,c828613196178f13c80f56502b126f52c3ac92d7@45.136.28.158:26656'
CHAIN_BINARY='cardchaind'
NODE_HOME="${NODE_HOME:-$HOME/.cardchain-testnet15}"
BIN_DIR="$HOME/go/bin"

echo -n "Enter your validator name: "
read -r NODE_MONIKER

if [ -e "$NODE_HOME" ]; then
	echo "$NODE_HOME already exists. Nothing was changed."
	echo "Use a fresh directory, e.g. NODE_HOME=\$HOME/.cardchain-testnet15-new ./Testnet/Cardchain_install.sh"
	exit 1
fi

echo "Installing dependencies (jq, curl, wget)..."
sudo apt-get install -y jq curl wget

WORK_DIR="$(mktemp -d)"
echo "Downloading and verifying binary..."
wget -q "$RELEASE_URL/cardchaind" -O "$WORK_DIR/cardchaind"
echo "$BINARY_SHA256  $WORK_DIR/cardchaind" | sha256sum -c -
mkdir -p "$BIN_DIR"
if [ -e "$BIN_DIR/$CHAIN_BINARY" ]; then
	cp -p "$BIN_DIR/$CHAIN_BINARY" "$BIN_DIR/$CHAIN_BINARY.before-cardtestnet-15"
	echo "Previous binary kept as $BIN_DIR/$CHAIN_BINARY.before-cardtestnet-15"
fi
install -m 0755 "$WORK_DIR/cardchaind" "$BIN_DIR/$CHAIN_BINARY"
export PATH="$PATH:$BIN_DIR"
"$CHAIN_BINARY" version --long | grep -E '^(version|commit):'

echo "Downloading and verifying genesis (about 270 MB)..."
wget -q "$RELEASE_URL/genesis.json.gz" -O "$WORK_DIR/genesis.json.gz"
gzip -d "$WORK_DIR/genesis.json.gz"
echo "$GENESIS_SHA256  $WORK_DIR/genesis.json" | sha256sum -c -

echo "Initializing node in $NODE_HOME..."
"$CHAIN_BINARY" init "$NODE_MONIKER" --chain-id "$CHAIN_ID" --home "$NODE_HOME" > /dev/null
install -m 0644 "$WORK_DIR/genesis.json" "$NODE_HOME/config/genesis.json"
"$CHAIN_BINARY" config set client chain-id "$CHAIN_ID" --home "$NODE_HOME"
rm -rf "$WORK_DIR"

echo "Configuring peers, minimum gas price and pruning..."
sed -i -e "s|^persistent_peers *=.*|persistent_peers = \"$PEERS\"|" -e 's|^seeds *=.*|seeds = ""|' -e 's|^indexer *=.*|indexer = "null"|' "$NODE_HOME/config/config.toml"
sed -i -e 's|^minimum-gas-prices *=.*|minimum-gas-prices = "0ubpf"|' \
	-e 's|^pruning *=.*|pruning = "custom"|' \
	-e 's|^pruning-keep-recent *=.*|pruning-keep-recent = "100"|' \
	-e 's|^pruning-interval *=.*|pruning-interval = "10"|' "$NODE_HOME/config/app.toml"
"$CHAIN_BINARY" genesis validate-genesis --home "$NODE_HOME"

echo "Setting up cosmovisor..."
mkdir -p "$NODE_HOME/cosmovisor/genesis/bin"
install -m 0755 "$BIN_DIR/$CHAIN_BINARY" "$NODE_HOME/cosmovisor/genesis/bin/$CHAIN_BINARY"
if ! command -v cosmovisor > /dev/null && [ ! -x "$BIN_DIR/cosmovisor" ]; then
	GO111MODULE=on go install cosmossdk.io/tools/cosmovisor/cmd/cosmovisor@latest
fi

SERVICE=/etc/systemd/system/cosmovisor.service
if [ -e "$SERVICE" ]; then
	echo "Stopping the previous cosmovisor.service (old chain). Its node home and keys are kept."
	sudo systemctl stop cosmovisor.service || true
	sudo cp -p "$SERVICE" "$SERVICE.before-cardtestnet-15"
fi
sudo tee "$SERVICE" > /dev/null <<EOF
[Unit]
Description=Cosmovisor service (cardtestnet-15)
After=network-online.target

[Service]
User=$USER
ExecStart=$BIN_DIR/cosmovisor run start --home $NODE_HOME
Restart=always
RestartSec=3
LimitNOFILE=65535
Environment='DAEMON_NAME=$CHAIN_BINARY'
Environment='DAEMON_HOME=$NODE_HOME'
Environment='DAEMON_ALLOW_DOWNLOAD_BINARIES=false'
Environment='DAEMON_RESTART_AFTER_UPGRADE=true'
Environment='DAEMON_LOG_BUFFER_SIZE=512'
Environment='UNSAFE_SKIP_BACKUP=true'

[Install]
WantedBy=multi-user.target
EOF

echo "Starting cosmovisor.service..."
sudo systemctl daemon-reload
sudo systemctl enable cosmovisor.service
sudo systemctl start cosmovisor.service

echo "The first start loads a large genesis and can take a few minutes."
until curl -s localhost:26657/status > /dev/null; do
	echo "Waiting for the node to start..."
	sleep 30
done
while [ "$(curl -s localhost:26657/status | jq -r '.result.sync_info.catching_up')" != "false" ]; do
	echo "Catching up. Sleeping for 1 minute."
	sleep 60
done

echo "Synchronized with $CHAIN_ID."
echo "Your previous wallets keep their addresses and balances on $CHAIN_ID."
echo "Next: ./Testnet/Cardchain_create_validator.sh"

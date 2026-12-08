#!/bin/bash -i
set -euo pipefail

CHAIN_ID=cardtestnet-15
NODE_HOME="${NODE_HOME:-$HOME/.cardchain-testnet15}"
KEYRING_HOME="${KEYRING_HOME:-$HOME/.cardchaind}"
KEYRING_BACKEND="${KEYRING_BACKEND:-test}"
KEY_NAME="${KEY_NAME:-validator}"

echo -n "Enter your validator name: "
read -r NODE_MONIKER

if [ "$(curl -s localhost:26657/status | jq -r '.result.sync_info.catching_up')" != "false" ]; then
	echo "Your node is not synchronized yet. Wait until catching_up is false."
	exit 1
fi

echo "Using key '$KEY_NAME' from $KEYRING_HOME (backend $KEYRING_BACKEND):"
cardchaind keys show "$KEY_NAME" -a --keyring-backend "$KEYRING_BACKEND" --home "$KEYRING_HOME"

VALIDATOR_FILE="$(mktemp)"
cat > "$VALIDATOR_FILE" <<EOF
{
  "pubkey": $(cardchaind comet show-validator --home "$NODE_HOME"),
  "amount": "1000000ubpf",
  "moniker": "$NODE_MONIKER",
  "identity": "",
  "website": "",
  "security": "",
  "details": "",
  "commission-rate": "0.1",
  "commission-max-rate": "0.5",
  "commission-max-change-rate": "0.1",
  "min-self-delegation": "1"
}
EOF

echo "Create Validator..."
cardchaind tx staking create-validator "$VALIDATOR_FILE" \
  --from "$KEY_NAME" \
  --keyring-backend "$KEYRING_BACKEND" \
  --home "$KEYRING_HOME" \
  --node tcp://localhost:26657 \
  --chain-id "$CHAIN_ID" \
  --fees 0ubpf \
  --yes
rm -f "$VALIDATOR_FILE"

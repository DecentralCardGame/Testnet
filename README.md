# Cardchain Testnet 15

`cardtestnet-15` is a **new chain**, not an upgrade of cardtestnet-14. It started on
2026-12-08 at block height 4302316 from the reviewed 552-card state.

| | |
|---|---|
| Chain ID | `cardtestnet-15` |
| Release | [Cardchain v0.19.0-rc2](https://github.com/DecentralCardGame/Cardchain/releases/tag/v0.19.0-rc2) (binary `0.19.0-rc1-88d1f939`) |
| Genesis SHA-256 | `45ee3da72e1c1b256ef1dc821587acdb8e88e159f6e927ebc52ab064f4cedfaf` |
| Peers | `6755d28bfae049f260da2c390063736953f4af83@152.53.103.89:32056`<br>`c828613196178f13c80f56502b126f52c3ac92d7@45.136.28.158:26656` |
| Minimum gas price | `0ubpf` (required: website, faucet and game send zero-fee transactions) |

**Your wallets stay valid.** Addresses and keys from earlier testnets work on cardtestnet-15.
Balances come from the reviewed state plus the published allocations. Do not delete your old
`~/.cardchaind` directory: it contains your keyring.

## Installation

The script installs the binary into `~/go/bin`, verifies binary and genesis checksums, creates
a **new** node directory `~/.cardchain-testnet15`, and runs the node with cosmovisor/systemd.
An existing `cosmovisor.service` for the old chain is stopped and its unit file backed up;
the old node directory is not deleted.

```
git clone https://github.com/DecentralCardGame/Testnet && chmod +x ./Testnet/*.sh && ./Testnet/Cardchain_install.sh
```

The first start loads a large genesis (about 390 MB JSON). Allow several GB of RAM and a few minutes.

## Create a validator

After the node is synchronized:

```
./Testnet/Cardchain_create_validator.sh
```

By default the script uses the key `validator` from the test keyring in `~/.cardchaind`.
Override with `KEY_NAME`, `KEYRING_HOME` or `KEYRING_BACKEND`, e.g.:

```
KEY_NAME=mykey KEYRING_BACKEND=os ./Testnet/Cardchain_create_validator.sh
```

Back up `~/.cardchain-testnet15/config/priv_validator_key.json`. Never share private keys or mnemonics.

## Remove the cardtestnet-15 node

Stops the service and deletes only `~/.cardchain-testnet15` (including this node's
`priv_validator_key.json`). Wallet keyrings elsewhere are kept.

```
./Testnet/Cardchain_remove.sh
```

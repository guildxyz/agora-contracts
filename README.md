# 🛰️ Agora Space Smart Contracts

The smart contracts in this repository are used by [agora.space](https://agora.space). The **Agora Space contract** allows users to lock tokens for a specified period. In return, **Agora Tokens** are minted and can later be swapped back once the timelock expires. A detailed article on the timelock implementation is available here: https://github.com/zgendao/agora.space/wiki/Timelock-implementation-possibilities-in-smart-contracts

The **Agora Space Factory** contract enables deploying both **Agora Space** and **Agora Token** contracts in a single transaction by specifying the community token.

The **Agora Bank** contract allows staking tokens to extend a community’s space capacity. In return, **Agora Member Tokens** are minted, and rewards are distributed proportionally per block.

---

## ⚙️ Requirements

To run this project, you need:

- Node.js 12.x: https://nodejs.org/download/release/latest-v12.x
- Truffle (compile, deploy, test): https://www.trufflesuite.com/truffle
- (optional) Ganache for local testing  
    Install CLI globally:  
        npm install -g ganache-cli
- (optional) `.env` file for environment variables (see “Example .env” below)

### Example .env

    MNEMONIC='your 12-word seed phrase'
    INFURA_ID='your-infura-project-id'
    ETHERSCAN_API_KEY='your-etherscan-api-key'

---

## 🧩 Before Deployment

Clone the repository and install dependencies:

    npm install

### 1) Agora Member Token contract

Open `migrations/2_deploy_ago.js` and set the initial supply (in wei):

    const initialSupply = 0;

Change `0` to your desired initial supply.

### 2) Agora Bank contract

Open `migrations/3_deploy_bank.js` and set the token address (AGO):

    const agoAddress = "INSERT_HERE";

Replace with the Agora Member Token (AGO) address.

### 3) Agora Space contract

Open `migrations/4_deploy_space.js` and set:

    const tokenAddress = "INSERT_HERE";
    const stakeTokenName = "Agora.space Token";

- `tokenAddress`: address of the token to be staked  
- `stakeTokenName`: name of the reward token (e.g., “Agora.space WETH Token”)

---

## 🚀 Deployment

Deploy contracts to a specific network:

    truffle migrate --network [networkName]

Networks can be configured in `truffle-config.js`. Preconfigured:

- development (local)
- ethereum (Mainnet)
- goerli (Görli Testnet)
- kovan (Kovan Testnet)
- ropsten (Ropsten Testnet)
- bsc (Binance Smart Chain)
- bsctest (BSC Testnet)
- polygon (Polygon Mainnet)
- mumbai (Polygon Mumbai Testnet)

### Partial deployment (specific scripts)

    truffle migrate -f [start] --to [end] --network [name]

Script indices:

- 1 – Migrations
- 2 – Agora Member Token
- 3 – Agora Bank
- 4 – Agora Space and its token

If a script fails before deployment starts, run script 1 first.

---

## 🧠 After Deployment

### Verification

Use truffle-plugin-verify for automatic Etherscan verification:  
https://github.com/rkalis/truffle-plugin-verify

    truffle run verify [ContractName] --network [NetworkName]

### Agora Member Token (roles)

- `DEFAULT_ADMIN_ROLE` is initially the deployer. If the deployer is not the governance wallet:
  - Grant admin role to governance
  - Revoke admin from deployer
- Governance grants `MINTER_ROLE` to the **Agora Bank** contract(s)
- Only `MINTER_ROLE` can mint; restricting it to Bank contracts is strongly recommended

Monitor role changes via:

    RoleGranted(bytes32 indexed role, address indexed account, address indexed sender)

### Agora Space ownership

The deployment script should transfer the token’s ownership to **AgoraSpace** automatically. If it fails, transfer ownership manually.

---

## 🧪 Tests

Run all unit tests:

    npm test

Run tests for a specific file (example):

    npm test ./test/AgoraSpaceTest.js

---

## ✅ Summary

| Contract                | Purpose                               |
|-------------------------|----------------------------------------|
| AgoraMemberToken (AGO)  | ERC-20 with role-based governance      |
| AgoraBank               | Staking + reward distribution          |
| AgoraSpace              | Timelocked staking mechanism           |
| AgoraSpaceFactory       | One-shot deployment of Space + Token   |

🪐 **Agora.Space — Building decentralized community ecosystems, one smart contract at a time.**

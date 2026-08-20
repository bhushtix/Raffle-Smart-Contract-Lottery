# 🎟️ Decentralized Smart Contract Lottery (Raffle)

A provably fair, verifiable, and automated decentralized lottery smart contract built using **Solidity**, **Foundry**, and **Chainlink VRF v2.5** deployed on the Ethereum Sepolia testnet.

## 📖 Table of Contents
- [About The Project](#-about-the-project)
- [How It Works (Lifecycle)](#-how-it-works-lifecycle)
- [Tech Stack & Architecture](#-tech-stack--architecture)
- [Getting Started & Installation](#-getting-started--installation)
- [Live Deployment Details](#-live-deployment-details)

## 🎯 About The Project
Building a secure lottery on a public blockchain introduces a major challenge: **true randomness**. Traditional random number generation on-chain can be manipulated by validators. 

This project solves that by integrating **Chainlink VRF (Verifiable Random Function) v2.5**, guaranteeing that the winner selection process is cryptographically provable, tamper-proof, and transparent.

## ⚙️ How It Works (Lifecycle)
1. **Entering the Lottery:** Users call `enterRaffle()` and send a fixed amount of ETH.
2. **Checking Upkeep (`checkUpkeep`):** Chainlink Automation checks if enough time has passed and players have entered.
3. **Requesting Randomness (`performUpkeep`):** The contract locks entries and requests a random word from Chainlink VRF v2.5.
4. **Picking the Winner (`fulfillRandomWords`):** A random index is chosen, funds are transferred to the winner, and the raffle resets to `OPEN`.

## 🛠️ Tech Stack & Architecture
- **Language:** Solidity (v0.8.20+)
- **Framework:** Foundry (`forge`, `cast`, `anvil`)
- **Oracle:** Chainlink VRF v2.5 (Subscription Model)
- **Network:** Ethereum Sepolia Testnet

## 🚀 Getting Started
```bash
git clone [https://github.com/bhushtix/Raffle-Smart-Contract-Lottery.git](https://github.com/bhushtix/Raffle-Smart-Contract-Lottery.git)
cd Raffle-Smart-Contract-Lottery
forge install
forge test

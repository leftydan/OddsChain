# OddsChain

A decentralized multi-sport betting protocol built on the Stacks blockchain with dynamic odds calculation and community-driven liquidity pools.

## Overview

OddsChain is a trustless betting platform that enables users to create betting markets for various sports, provide liquidity to earn fees, and place bets with dynamically calculated odds. The protocol uses liquidity pools to determine odds in real-time, creating a fair and transparent betting experience.

## Features

- **Multi-Sport Support**: Create betting markets for football, basketball, baseball, soccer, tennis, and more
- **Dynamic Odds Calculation**: Odds adjust automatically based on liquidity distribution and betting activity
- **Liquidity Pools**: Earn fees by providing liquidity to betting markets
- **Decentralized Market Creation**: Any user can create betting markets for sporting events
- **Trustless Settlement**: Market creators or contract owner settle markets with verifiable outcomes
- **Multiple Outcomes**: Support for markets with up to 10 different possible outcomes
- **Fee Collection**: 5% protocol fee on all bets to sustain the platform
- **Secure Withdrawals**: Claim winnings and withdraw liquidity after market settlement

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity v2
- **Epoch**: 2.5
- **Fee Structure**: 5% (500 basis points) on all bets
- **Maximum Outcomes per Market**: 10
- **Maximum Bets per User per Market**: 100
- **Currency**: STX tokens

### Sport Types

Markets can be created for various sports using the following type identifiers:

- `0` - Football
- `1` - Basketball
- `2` - Baseball
- `3` - Soccer
- `4` - Tennis
- Additional sports can be represented using higher integer values

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (optional, for testing)
- [Stacks wallet](https://www.hiro.so/wallet) for interaction

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-username/OddsChain.git
cd OddsChain
```

2. Navigate to the contract directory:
```bash
cd OddsChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating a Betting Market

Create a new betting market for a sporting event:

```clarity
;; Create a football market with 2 outcomes (team A wins or team B wins)
;; Settlement time is block height 1000000
(contract-call? .OddsChain create-market
  u0                                    ;; sport-type: Football
  "Super Bowl 2025: Team A vs Team B"   ;; description
  u2                                    ;; outcome-count: 2 outcomes
  u1000000)                             ;; settlement-time: block height
```

### Adding Liquidity

Provide liquidity to a market to earn fees:

```clarity
;; Add 1000 STX to market ID 0
(contract-call? .OddsChain add-liquidity
  u0          ;; market-id
  u1000000000) ;; amount in micro-STX (1000 STX)
```

### Placing a Bet

Place a bet on a specific outcome:

```clarity
;; Bet 100 STX on outcome 1 (Team B wins) in market 0
(contract-call? .OddsChain place-bet
  u0         ;; market-id
  u1         ;; outcome
  u100000000) ;; amount in micro-STX (100 STX)
```

### Checking Current Odds

Get the current odds for a specific outcome:

```clarity
;; Get odds for betting 50 STX on outcome 0 in market 0
(contract-call? .OddsChain get-current-odds
  u0         ;; market-id
  u0         ;; outcome
  u50000000) ;; bet-amount in micro-STX
```

### Settling a Market

Market creator or contract owner settles the market with the winning outcome:

```clarity
;; Settle market 0 with outcome 1 as the winner
(contract-call? .OddsChain settle-market
  u0  ;; market-id
  u1) ;; winning-outcome
```

### Claiming Winnings

Winners claim their payouts after market settlement:

```clarity
;; Claim winnings for bet ID 5
(contract-call? .OddsChain claim-winnings u5)
```

### Withdrawing Liquidity

Liquidity providers withdraw their funds after market settlement:

```clarity
;; Withdraw liquidity from market 0
(contract-call? .OddsChain withdraw-liquidity u0)
```

## Contract Functions Documentation

### Public Functions

#### create-market
```clarity
(create-market (sport-type uint) (description (string-ascii 256)) (outcome-count uint) (settlement-time uint))
```
Creates a new betting market. Returns the market ID.

**Parameters:**
- `sport-type`: Integer representing the sport category
- `description`: Text description of the betting event (max 256 characters)
- `outcome-count`: Number of possible outcomes (must be > 1)
- `settlement-time`: Block height when the market can be settled

**Returns:** `(ok market-id)` or error

---

#### add-liquidity
```clarity
(add-liquidity (market-id uint) (amount uint))
```
Add liquidity to a market's pool. Liquidity providers earn a share of fees.

**Parameters:**
- `market-id`: The market to provide liquidity to
- `amount`: Amount of STX to add (in micro-STX)

**Returns:** `(ok new-total-amount)` or error

---

#### place-bet
```clarity
(place-bet (market-id uint) (outcome uint) (amount uint))
```
Place a bet on a specific outcome with dynamic odds.

**Parameters:**
- `market-id`: The market to bet on
- `outcome`: The outcome to bet on (0-indexed)
- `amount`: Bet amount in micro-STX (includes 5% fee)

**Returns:** `(ok bet-id)` or error

---

#### settle-market
```clarity
(settle-market (market-id uint) (winning-outcome uint))
```
Settle a market with the winning outcome. Only callable by market creator or contract owner.

**Parameters:**
- `market-id`: The market to settle
- `winning-outcome`: The outcome that won (0-indexed)

**Returns:** `(ok true)` or error

---

#### claim-winnings
```clarity
(claim-winnings (bet-id uint))
```
Claim winnings from a winning bet after market settlement.

**Parameters:**
- `bet-id`: The bet to claim winnings for

**Returns:** `(ok payout-amount)` or error

---

#### withdraw-liquidity
```clarity
(withdraw-liquidity (market-id uint))
```
Withdraw liquidity from a settled market.

**Parameters:**
- `market-id`: The market to withdraw liquidity from

**Returns:** `(ok withdrawn-amount)` or error

---

#### close-market
```clarity
(close-market (market-id uint))
```
Close a market to prevent new bets. Only callable by market creator or contract owner.

**Parameters:**
- `market-id`: The market to close

**Returns:** `(ok true)` or error

---

#### withdraw-fees
```clarity
(withdraw-fees)
```
Withdraw accumulated protocol fees. Only callable by contract owner.

**Returns:** `(ok fee-amount)` or error

---

### Read-Only Functions

#### get-market
```clarity
(get-market (market-id uint))
```
Retrieve market details including status, liquidity, and outcomes.

---

#### get-bet
```clarity
(get-bet (bet-id uint))
```
Retrieve bet details including amount, odds, and payout information.

---

#### get-liquidity-pool
```clarity
(get-liquidity-pool (market-id uint) (provider principal))
```
Get liquidity pool information for a specific provider.

---

#### get-outcome-pool
```clarity
(get-outcome-pool (market-id uint) (outcome uint))
```
Get the total amount bet on a specific outcome.

---

#### get-user-market-bets
```clarity
(get-user-market-bets (user principal) (market-id uint))
```
Get all bet IDs for a user in a specific market.

---

#### get-current-odds
```clarity
(get-current-odds (market-id uint) (outcome uint) (bet-amount uint))
```
Calculate the current odds for betting a specific amount on an outcome.

---

#### get-market-nonce
```clarity
(get-market-nonce)
```
Get the current market counter (next market ID).

---

#### get-bet-nonce
```clarity
(get-bet-nonce)
```
Get the current bet counter (next bet ID).

---

#### get-protocol-fees
```clarity
(get-protocol-fees)
```
Get the total accumulated protocol fees.

---

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify the deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production settings

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify the contract on the Stacks explorer

### Post-Deployment Steps

1. Document the deployed contract address
2. Verify all functions work as expected
3. Set up monitoring for contract events
4. Update frontend/interface with contract address
5. Announce deployment to users

## Odds Calculation

OddsChain uses a dynamic odds calculation algorithm based on liquidity distribution:

```
odds = (total_liquidity * 1000) / (outcome_pool + bet_amount)
```

- **Higher liquidity on an outcome** = Lower odds (less potential payout)
- **Lower liquidity on an outcome** = Higher odds (more potential payout)
- Odds are represented as integers multiplied by 1000 (e.g., 2500 = 2.5x)
- Default odds are 2.0x when no liquidity exists

### Example

If a market has 1000 STX total liquidity:
- Outcome A has 600 STX bet on it
- Outcome B has 400 STX bet on it

A 100 STX bet on Outcome A would get odds of approximately 1.43x
A 100 STX bet on Outcome B would get odds of approximately 2.0x

## Security Notes

### Auditing

This smart contract has not been professionally audited. Users should exercise caution and only bet amounts they can afford to lose.

### Known Considerations

1. **Market Settlement**: Markets must be settled by the creator or contract owner. This introduces trust assumptions.
2. **Fee Collection**: The contract owner can withdraw accumulated fees at any time.
3. **Liquidity Risk**: Liquidity providers bear the risk of losing funds if bettors win.
4. **Block Height**: Settlement times are based on block heights, not timestamps.
5. **Maximum Limits**: Each user can have up to 100 bets per market.

### Best Practices for Users

- **Market Creators**: Only create markets you can reliably settle with accurate information
- **Liquidity Providers**: Understand the risk of providing liquidity to betting markets
- **Bettors**: Verify market details and settlement conditions before placing bets
- **All Users**: Start with small amounts to understand the protocol mechanics

### Access Control

- **Contract Owner**: Can settle any market and withdraw protocol fees
- **Market Creator**: Can settle and close their own markets
- **All Users**: Can create markets, add liquidity, and place bets

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | err-owner-only | Action restricted to contract owner |
| 101 | err-not-found | Market, bet, or resource not found |
| 102 | err-already-exists | Resource already exists |
| 103 | err-insufficient-balance | Insufficient balance for operation |
| 104 | err-market-closed | Market is closed for betting |
| 105 | err-market-settled | Market already settled |
| 106 | err-invalid-outcome | Invalid outcome specified |
| 107 | err-market-not-settled | Market not yet settled |
| 108 | err-already-claimed | Winnings already claimed |
| 109 | err-invalid-amount | Invalid amount specified |
| 110 | err-unauthorized | Unauthorized action |

## License

This project is open source. Please review the LICENSE file for details.

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## Support

For questions, issues, or feature requests, please open an issue on the GitHub repository.

## Disclaimer

OddsChain is experimental software. Use at your own risk. The developers are not responsible for any losses incurred through the use of this protocol. Betting may be regulated or prohibited in your jurisdiction. Users are responsible for compliance with local laws.

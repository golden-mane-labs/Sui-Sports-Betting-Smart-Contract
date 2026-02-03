# Sui Sports Betting Smart Contract

A decentralized sports betting platform built on the Sui blockchain using Move language.

## Deployed Contract (Devnet)

| Item | Address |
|------|---------|
| **Network** | Devnet |
| **Package ID** | `0xc5d18f0958ca9b3ce3cc821d1e29f27bddfe9a2b9e57936029566a222ed48d7a` |
| **AdminCap ID** | `0x39733bd7ee0858de179ad8b4c39e41ae23dfefafe98a4d76060605b39538b43f` |
| **UpgradeCap ID** | `0xa3787d9b9221be12d08111d412a620883a30877b410e93f3aec19a6aa2b50ab1` |
| **Admin Wallet** | `0xc565f3db755f80917f5a889b4eb10ec7b63980b609fe50d94693c4d6b170e720` |
| **Transaction** | `8XNGrcgeGGw6o9hMiBPcr6QMvze1Cgd8eaX534K8755d` |

### Explorer Links
- [View Package on SuiScan](https://suiscan.xyz/devnet/object/0xc5d18f0958ca9b3ce3cc821d1e29f27bddfe9a2b9e57936029566a222ed48d7a)
- [View Transaction on SuiScan](https://suiscan.xyz/devnet/tx/8XNGrcgeGGw6o9hMiBPcr6QMvze1Cgd8eaX534K8755d)

## Features

- **Create Betting Events**: Admins can create sports events with two teams and an optional draw outcome
- **Place Bets**: Users can bet on Team A, Team B, or Draw
- **Automatic Payout Calculation**: Winnings are calculated based on the betting pool
- **Platform Fees**: Configurable fee percentage (in basis points)
- **Event Cancellation**: Support for cancelling events with full refunds
- **Secure**: Uses Sui's object model for safe asset management

## Contract Structure

### Objects

- **AdminCap**: Admin capability for managing the platform
- **BettingEvent**: Represents a sports match/event
- **Bet**: Represents a user's bet on an event

### Event Outcomes

- `0` = Team A wins
- `1` = Team B wins
- `2` = Draw

### Event Status

- `0` = Open (accepting bets)
- `1` = Closed (no more bets)
- `2` = Resolved (winner declared)
- `3` = Cancelled (refunds available)

## Functions

### Admin Functions

| Function | Description |
|----------|-------------|
| `create_event` | Create a new betting event |
| `close_betting` | Stop accepting bets |
| `resolve_event` | Declare the winning outcome |
| `cancel_event` | Cancel event (enables refunds) |
| `withdraw_fees` | Withdraw accumulated platform fees |

### User Functions

| Function | Description |
|----------|-------------|
| `place_bet` | Place a bet on an event |
| `claim_winnings` | Claim winnings for a winning bet |
| `claim_refund` | Claim refund for cancelled event |

### View Functions

| Function | Description |
|----------|-------------|
| `get_outcome_total` | Get total amount bet on an outcome |
| `get_total_pool` | Get total betting pool size |
| `get_event_status` | Get current event status |
| `is_winning_bet` | Check if a bet is a winner |
| `get_bet_info` | Get bet details |

## Prerequisites

- [Sui CLI](https://docs.sui.io/build/install) installed
- Sui wallet with some SUI tokens (for testnet/mainnet)

## Build

```bash
sui move build
```

## Test

```bash
sui move test
```

## Deploy

### Testnet

```bash
sui client publish --gas-budget 100000000
```

### Mainnet

```bash
sui client switch --env mainnet
sui client publish --gas-budget 100000000
```

## Usage Example

### 1. Create an Event (Admin)

```bash
sui client call \
  --package <PACKAGE_ID> \
  --module sports_betting \
  --function create_event \
  --args <ADMIN_CAP_ID> \
  "0x4d616e636865737465722055746420767320417273656e616c" \
  "0x4d616e6368657374657220557464" \
  "0x417273656e616c" \
  250 \
  --gas-budget 10000000
```

### 2. Place a Bet

```bash
sui client call \
  --package <PACKAGE_ID> \
  --module sports_betting \
  --function place_bet \
  --args <EVENT_ID> 0 <COIN_ID> \
  --gas-budget 10000000
```

### 3. Resolve Event (Admin)

```bash
sui client call \
  --package <PACKAGE_ID> \
  --module sports_betting \
  --function resolve_event \
  --args <ADMIN_CAP_ID> <EVENT_ID> 0 \
  --gas-budget 10000000
```

### 4. Claim Winnings

```bash
sui client call \
  --package <PACKAGE_ID> \
  --module sports_betting \
  --function claim_winnings \
  --args <EVENT_ID> <BET_ID> \
  --gas-budget 10000000
```

## Fee Structure

Fees are specified in basis points (bps):
- 100 bps = 1%
- 250 bps = 2.5%
- 500 bps = 5%

Fees are deducted from the total pool when the event is resolved.

## Security Considerations

1. Only the admin (holder of `AdminCap`) can create/resolve/cancel events
2. Bets can only be placed while events are open
3. Winnings can only be claimed once per bet
4. Cancelled events provide full refunds

## License

MIT License

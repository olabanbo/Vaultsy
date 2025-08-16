# Vaultsy 🐉💰

A fantasy-themed treasure accumulation smart contract built on the Stacks blockchain. Hoard STX tokens like an ancient dragon and earn rewards through mystical tributes, with special bonuses for long-term treasure keepers who awaken ancient dragon powers.

## Overview

Vaultsy is a staking contract that allows users to deposit STX tokens (referred to as "treasures") and earn yield over time. The contract features a unique fantasy theme where users are "hoarders" who accumulate treasures in their dragon lair, earning "tributes" as rewards.

### Key Features

- 🏰 **Treasure Hoarding**: Deposit STX tokens to start accumulating rewards
- ⚡ **Ancient Powers**: Unlock 2x reward multiplier after 150 days of hoarding
- 💎 **Compound Growth**: Earn 5% annual base rate on your hoarded treasures
- 🛡️ **Emergency Escape**: Withdraw all funds instantly (forfeiting unclaimed rewards)
- 👑 **Dragon Lord Controls**: Admin functions for contract management

## Contract Constants

| Constant | Value | Description |
|----------|--------|-------------|
| `MIN-TREASURE-AMOUNT` | 1 STX | Minimum deposit amount |
| `MOON-CYCLES-PER-DAY` | 144 | Blocks per day approximation |
| `ANCIENT-POWER-THRESHOLD` | 21,600 blocks | ~150 days to unlock ancient powers |
| `ANCIENT-POWER-MULTIPLIER` | 2x | Reward multiplier for ancient power holders |
| `BASE-TREASURE-GROWTH-RATE` | 5% | Annual base reward rate |

## Functions

### Public Functions (Users)

#### `hoard-treasure(amount)`
Deposit STX tokens to start or add to your treasure hoard.

**Parameters:**
- `amount` (uint): Amount of STX to deposit (minimum 1 STX)

**Requirements:**
- Lair must not be sealed
- Amount must be ≥ 1 STX
- User must have sufficient STX balance

#### `claim-tributes()`
Claim accumulated reward tributes from your hoard.

**Returns:** Amount of STX claimed

**Requirements:**
- Must have an active hoard
- Must have pending tributes to claim
- Treasure vault must have sufficient funds

#### `release-treasure(amount)`
Withdraw a specific amount from your hoard (claims pending tributes first).

**Parameters:**
- `amount` (uint): Amount of STX to withdraw

**Requirements:**
- Must have sufficient hoarded treasure
- Automatically claims pending tributes before withdrawal

#### `emergency-treasure-escape()`
Emergency withdrawal of all hoarded treasure, forfeiting any unclaimed tributes.

**Returns:** Total amount withdrawn

### Read-Only Functions

#### `get-hoard-info(hoarder)`
Get detailed information about a hoarder's treasure status.

**Returns:**
```clarity
{
  treasure-amount: uint,
  hoard-start-cycle: uint,
  last-tribute-cycle: uint,
  total-tributes: uint
}
```

#### `get-ancient-power-status(hoarder)`
Check if a hoarder has unlocked ancient dragon powers.

**Returns:**
```clarity
{
  has-ancient-power: bool,
  power-awakening-cycle: uint,
  days-of-hoarding: uint
}
```

#### `calculate-pending-tributes(hoarder)`
Calculate how many tributes a hoarder can currently claim.

**Returns:** Amount of pending tributes in STX

#### `get-total-hoarded()`
Get the total amount of STX currently hoarded across all users.

#### `get-treasure-vault()`
Get the current balance of the reward treasury.

#### `is-lair-sealed()`
Check if new deposits are currently disabled.

### Admin Functions (Dragon Lord Only)

#### `add-treasure-to-vault(amount)`
Add STX to the reward treasury for paying out tributes.

#### `set-lair-sealed(sealed)`
Enable or disable new treasure hoarding.

#### `dragon-lord-withdrawal(amount)`
Admin withdrawal function for contract management.

## Ancient Dragon Powers 🔮

After hoarding treasures for 150 days (21,600 blocks), hoarders awaken ancient dragon powers:

- **2x Tribute Multiplier**: All future tributes are doubled
- **Permanent Status**: Once awakened, powers remain active for the entire hoarding duration
- **Compound Effect**: Higher returns for long-term commitment

## Reward Calculation

Tributes are calculated using the formula:

```
base_tribute = (treasure_amount × 5% × cycles_hoarded) / (365 × 144 × 100)
final_tribute = base_tribute × multiplier
```

Where:
- `multiplier` = 2.0 if ancient powers are active, 1.0 otherwise
- `cycles_hoarded` = blocks since last tribute claim

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR-NOT-THE-DRAGON-LORD` | Only Dragon Lord can perform this action |
| u101 | `ERR-INSUFFICIENT-TREASURE` | Not enough STX for the operation |
| u102 | `ERR-NO-HOARD-FOUND` | No active hoard exists for this user |
| u103 | `ERR-EMPTY-COFFERS` | Insufficient balance for transfer |
| u104 | `ERR-DRAGON-SLUMBERS` | (Reserved for future use) |
| u105 | `ERR-LAIR-SEALED` | New hoarding is currently disabled |

## Usage Examples

### Starting Your Hoard
```clarity
;; Hoard 10 STX tokens
(contract-call? .dragon-hoard hoard-treasure u10000000)
```

### Checking Your Status
```clarity
;; Get your hoard information
(contract-call? .dragon-hoard get-hoard-info tx-sender)

;; Check if you have ancient powers
(contract-call? .dragon-hoard get-ancient-power-status tx-sender)

;; See pending tributes
(contract-call? .dragon-hoard calculate-pending-tributes tx-sender)
```

### Claiming Rewards
```clarity
;; Claim your accumulated tributes
(contract-call? .dragon-hoard claim-tributes)
```

### Withdrawing Treasure
```clarity
;; Withdraw 5 STX (claims tributes first)
(contract-call? .dragon-hoard release-treasure u5000000)

;; Emergency withdrawal (forfeit tributes)
(contract-call? .dragon-hoard emergency-treasure-escape)
```

## Security Features

- **Admin Controls**: Dragon Lord can seal the lair to prevent new deposits during emergencies
- **Balance Checks**: All transfers verify sufficient balances before execution
- **Emergency Exit**: Users can always withdraw their principal, even if tributes run out
- **Overflow Protection**: Mathematical operations are designed to prevent overflow

## Deployment Notes

1. **Initial Setup**: The contract deployer becomes the Dragon Lord
2. **Funding Required**: Dragon Lord must add STX to the treasure vault to pay tributes
3. **Block Time**: Calculations assume ~10 minute block times (144 blocks/day)
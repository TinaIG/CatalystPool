# CatalystPool

A quadratic funding protocol on Stacks that catalyzes public good projects by amplifying grassroots community support through a democratic funding multiplier.

## Overview

CatalystPool implements a quadratic funding mechanism where individual pledges to initiatives are multiplied by a shared fund. The protocol ensures that projects with broader community support receive proportionally larger multiplier bonuses, preventing plutocratic dominance and promoting democratic resource allocation.

## Key Features

- **Quadratic Multiplier**: Initiatives receive bonus funding based on the square root of supporter count
- **Time-bound Campaigns**: Funding campaigns operate within defined block ranges for transparency
- **Multiplier Fund**: Sponsors contribute to a shared pool that amplifies individual pledges
- **Direct Withdrawals**: Initiative founders claim their funds directly after campaign settlement
- **Transparent Tracking**: All pledges and initiatives are recorded immutably on-chain

## How It Works

### For Campaign Organizers

1. **Launch Campaign**: Create a new funding campaign with a name, description, and duration
2. **Build Multiplier Fund**: Accept deposits from sponsors to amplify community pledges
3. **Accept Initiatives**: Projects register their initiatives during the campaign period
4. **Settle Campaign**: Close the campaign after the deadline and enable fund withdrawals

### For Initiative Founders

1. **Register Initiative**: Submit your project with a name and description
2. **Gather Pledges**: Community members pledge STX to support your initiative
3. **Withdraw Funds**: After campaign settlement, claim your pledges plus multiplier bonus

### For Community Supporters

1. **Browse Initiatives**: Explore projects seeking funding
2. **Pledge Support**: Commit STX to initiatives you believe in
3. **Amplify Impact**: Your pledge is multiplied quadratically from the shared fund

## Contract Functions

### Public Functions

- `launch-campaign` - Create a new funding campaign
- `deposit-multiplier` - Contribute to the multiplier fund
- `register-initiative` - Submit an initiative for funding
- `pledge-support` - Back a specific initiative
- `settle-campaign` - Finalize the campaign and enable withdrawals (organizer only)
- `withdraw-funds` - Claim awarded funds (founder only)

### Read-Only Functions

- `get-campaign` - Retrieve campaign details
- `get-initiative` - Get initiative information
- `get-pledge` - View individual pledges
- `compute-multiplier-bonus` - Calculate quadratic bonus for an initiative

## Quadratic Funding Formula

The multiplier bonus for each initiative is calculated as:

```
multiplier_bonus = sqrt(supporter_count) × base_amount
```

This ensures that initiatives with more unique supporters (regardless of pledge size) receive larger bonuses, promoting broad-based community support over large individual contributions.

## Security Features

- Block-based time locks prevent premature actions
- Duplicate pledge prevention per supporter
- Authorization checks for organizers and founders
- Transparent on-chain record keeping
- Maximum protocol fee cap (10%)

## Example Usage

```clarity
;; Launch a funding campaign
(contract-call? .catalyst-pool launch-campaign 
  "Spring 2025 Public Goods" 
  "Funding community infrastructure and education projects"
  u2016) ;; ~2 weeks in blocks

;; Deposit to the multiplier fund
(contract-call? .catalyst-pool deposit-multiplier u1 u10000000000) ;; 10,000 STX

;; Register an initiative
(contract-call? .catalyst-pool register-initiative
  u1
  "Open Source Documentation Hub"
  "Creating comprehensive documentation for Stacks developers")

;; Pledge support to an initiative
(contract-call? .catalyst-pool pledge-support u1 u1 u5000000) ;; 5 STX

;; After campaign deadline, settle the campaign
(contract-call? .catalyst-pool settle-campaign u1)

;; Founder withdraws funds
(contract-call? .catalyst-pool withdraw-funds u1 u1)
```

## Architecture

### Data Structures

- **Campaigns**: Top-level funding periods with multiplier pools
- **Initiatives**: Individual projects seeking funding within campaigns
- **Pledge Ledger**: Records of supporter contributions to initiatives
- **Initiative Index**: Counter tracking initiatives per campaign

### State Flow

```
Campaign Launch → Initiative Registration → Pledge Period → Settlement → Fund Withdrawal
```

## Use Cases

- Public goods funding
- Open source project support
- Community infrastructure development
- Educational content creation
- Social impact initiatives
- Ecosystem development programs

## Best Practices

### For Organizers

- Set realistic campaign durations
- Secure multiplier fund commitments early
- Communicate campaign goals clearly
- Settle campaigns promptly after deadline

### For Founders

- Write clear, compelling initiative descriptions
- Engage with community before launch
- Provide progress updates during campaign
- Claim funds promptly after settlement

### For Supporters

- Review multiple initiatives before pledging
- Support projects aligned with your values
- Understand that multiple small pledges amplify impact
- Participate in community discussions

# BudgetDAO

A decentralized autonomous organization (DAO) smart contract for participatory budgeting and democratic municipal fund allocation on the Stacks blockchain.

## Overview

BudgetDAO enables communities to democratically propose, vote on, and execute budget allocation proposals. This framework is designed for municipal governments, community organizations, and any group that wants to implement transparent, decentralized budget management.

## Features

- **Proposal Creation**: Community members can submit detailed budget proposals with titles, descriptions, amounts, and recipient addresses
- **Democratic Voting**: Weighted voting system where registered voters can vote for or against proposals
- **Automatic Approval**: Proposals are automatically approved when they meet the 60% approval threshold
- **Budget Tracking**: Real-time tracking of total budget and remaining funds
- **Proposal Execution**: Approved proposals can be executed to allocate funds
- **Vote Transparency**: All votes are recorded on-chain with complete auditability
- **Time-Bound Voting**: Proposals have a fixed voting period (~10 days) to ensure timely decision-making
- **Prevent Double Voting**: Each voter can only vote once per proposal
- **Voting Power Management**: Flexible system for assigning voting power to participants

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Contract Name**: BudgetDAO
- **Version**: 1.0.0

### Key Parameters

- **Voting Period**: 1,440 blocks (~10 days, assuming 10-minute block times)
- **Approval Threshold**: 60% of votes cast must be in favor
- **Default Voting Power**: 1 (can be customized per voter)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js (v14 or higher)
- Git

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BudgetDAO
```

2. Navigate to the contract directory:
```bash
cd BudgetDAO_contract
```

3. Install dependencies (if any):
```bash
npm install
```

4. Run tests with Clarinet:
```bash
clarinet test
```

5. Start a local development environment:
```bash
clarinet console
```

## Usage Examples

### Initialize the DAO Budget

The contract owner must first initialize the DAO with a budget:

```clarity
(contract-call? .BudgetDAO initialize-budget u1000000)
```

This sets the total available budget to 1,000,000 micro-STX.

### Register Voters

The contract owner registers voters with their voting power:

```clarity
(contract-call? .BudgetDAO register-voter 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u10)
(contract-call? .BudgetDAO register-voter 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG u5)
```

### Create a Proposal

Any user can create a budget proposal:

```clarity
(contract-call? .BudgetDAO create-proposal
  "Community Park Renovation"
  "Renovate the central park with new playground equipment, benches, and landscaping to improve community spaces."
  u50000
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

Returns the proposal ID (e.g., `u1`).

### Vote on a Proposal

Registered voters can vote on active proposals:

```clarity
;; Vote in favor
(contract-call? .BudgetDAO vote u1 true)

;; Vote against
(contract-call? .BudgetDAO vote u1 false)
```

### Finalize a Proposal

After the voting period ends, anyone can finalize the proposal to determine if it passed:

```clarity
(contract-call? .BudgetDAO finalize-proposal u1)
```

Returns `true` if approved, `false` if rejected.

### Execute an Approved Proposal

Execute an approved proposal to allocate the funds:

```clarity
(contract-call? .BudgetDAO execute-proposal u1)
```

This marks the proposal as executed and deducts the amount from the total budget.

### Query Functions

Check proposal details:
```clarity
(contract-call? .BudgetDAO get-proposal u1)
```

Check remaining budget:
```clarity
(contract-call? .BudgetDAO get-remaining-budget)
```

Check if a voter has voted:
```clarity
(contract-call? .BudgetDAO has-voted u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Check if proposal is active:
```clarity
(contract-call? .BudgetDAO is-proposal-active u1)
```

Get voting power:
```clarity
(contract-call? .BudgetDAO get-voting-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### `initialize-budget`
```clarity
(define-public (initialize-budget (amount uint)))
```
Initializes the DAO with a total budget. Can only be called by the contract owner.

**Parameters:**
- `amount`: Total budget in micro-STX

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-NOT-AUTHORIZED (u100)`: Caller is not the contract owner
- `ERR-INVALID-AMOUNT (u107)`: Amount must be greater than zero

---

#### `register-voter`
```clarity
(define-public (register-voter (voter principal) (power uint)))
```
Registers a voter with specific voting power. Can only be called by the contract owner.

**Parameters:**
- `voter`: Principal address of the voter
- `power`: Voting power weight (e.g., u1, u10, u100)

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-NOT-AUTHORIZED (u100)`: Caller is not the contract owner

---

#### `create-proposal`
```clarity
(define-public (create-proposal
  (title (string-ascii 256))
  (description (string-ascii 1024))
  (amount uint)
  (recipient principal)))
```
Creates a new budget proposal. Anyone can create a proposal.

**Parameters:**
- `title`: Proposal title (max 256 characters)
- `description`: Detailed description (max 1024 characters)
- `amount`: Requested budget amount in micro-STX
- `recipient`: Principal address to receive funds if approved

**Returns:** `(ok proposal-id)` with the new proposal ID

**Errors:**
- `ERR-INVALID-AMOUNT (u107)`: Amount must be greater than zero
- `ERR-INSUFFICIENT-FUNDS (u104)`: Requested amount exceeds available budget

---

#### `vote`
```clarity
(define-public (vote (proposal-id uint) (vote-for bool)))
```
Cast a vote on an active proposal.

**Parameters:**
- `proposal-id`: ID of the proposal to vote on
- `vote-for`: `true` for yes, `false` for no

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-PROPOSAL-NOT-FOUND (u101)`: Proposal does not exist
- `ERR-VOTING-CLOSED (u103)`: Voting period has ended
- `ERR-ALREADY-VOTED (u102)`: Voter has already voted on this proposal

---

#### `finalize-proposal`
```clarity
(define-public (finalize-proposal (proposal-id uint)))
```
Finalizes a proposal after the voting period ends, determining approval status.

**Parameters:**
- `proposal-id`: ID of the proposal to finalize

**Returns:** `(ok bool)` - `true` if approved, `false` if rejected

**Errors:**
- `ERR-PROPOSAL-NOT-FOUND (u101)`: Proposal does not exist
- `ERR-VOTING-STILL-ACTIVE (u108)`: Voting period has not ended yet

---

#### `execute-proposal`
```clarity
(define-public (execute-proposal (proposal-id uint)))
```
Executes an approved proposal, allocating the budget.

**Parameters:**
- `proposal-id`: ID of the proposal to execute

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-PROPOSAL-NOT-FOUND (u101)`: Proposal does not exist
- `ERR-PROPOSAL-NOT-APPROVED (u105)`: Proposal was not approved
- `ERR-ALREADY-EXECUTED (u106)`: Proposal has already been executed
- `ERR-INSUFFICIENT-FUNDS (u104)`: Not enough budget remaining

---

### Read-Only Functions

#### `get-proposal`
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Retrieves full details of a proposal.

**Returns:** Proposal object or `none` if not found

---

#### `get-proposal-count`
```clarity
(define-read-only (get-proposal-count))
```
Gets the total number of proposals created.

**Returns:** `(ok uint)` - Total proposal count

---

#### `get-remaining-budget`
```clarity
(define-read-only (get-remaining-budget))
```
Gets the current remaining budget.

**Returns:** `(ok uint)` - Remaining budget in micro-STX

---

#### `has-voted`
```clarity
(define-read-only (has-voted (proposal-id uint) (voter principal)))
```
Checks if a voter has voted on a specific proposal.

**Returns:** `true` if voted, `false` otherwise

---

#### `get-voting-power`
```clarity
(define-read-only (get-voting-power (voter principal)))
```
Gets a voter's voting power.

**Returns:** `(ok uint)` - Voting power (defaults to u1 if not set)

---

#### `get-vote`
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Gets the vote details for a specific voter on a proposal.

**Returns:** Vote object or `none` if not voted

---

#### `is-proposal-active`
```clarity
(define-read-only (is-proposal-active (proposal-id uint)))
```
Checks if a proposal is currently accepting votes.

**Returns:** `(ok bool)` - `true` if active, `false` otherwise

## Deployment Guide

### Deploy to Testnet

1. Configure your testnet settings in `BudgetDAO_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Deploy to Mainnet

1. Configure your mainnet settings in `BudgetDAO_contract/settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Post-Deployment Steps

1. Initialize the budget:
```clarity
(contract-call? .BudgetDAO initialize-budget u<total-budget>)
```

2. Register initial voters:
```clarity
(contract-call? .BudgetDAO register-voter '<voter-address> u<voting-power>)
```

3. Verify deployment by checking the contract on the Stacks Explorer

## Security Notes

### Current Implementation

- **Access Control**: Only the contract owner can initialize the budget and register voters
- **Vote Integrity**: Each voter can only vote once per proposal, preventing double voting
- **Time Locks**: Proposals have time-bound voting periods to prevent indefinite voting
- **Budget Validation**: Proposals cannot request more than the available budget
- **Execution Safety**: Proposals must be approved and can only be executed once

### Known Limitations

1. **Fund Transfer**: The current implementation tracks budget allocation but does not include actual STX transfer logic. In production, integrate with `stx-transfer?` or a treasury contract.

2. **Voting Power Updates**: Once registered, voting power cannot be updated without contract modifications. Consider implementing a voting power update function for production use.

3. **Proposal Cancellation**: There is no mechanism to cancel or modify proposals after creation. Consider adding this functionality if needed.

4. **No Quorum Requirement**: The contract uses a simple approval threshold without requiring a minimum number of votes. You may want to add quorum requirements.

5. **Emergency Controls**: No emergency pause or withdrawal mechanisms exist. Consider adding these for production deployments.

### Best Practices

- Always test thoroughly on testnet before mainnet deployment
- Implement comprehensive access controls for critical functions
- Consider adding events/logs for important state changes
- Implement proper treasury management for actual fund transfers
- Regular audits and security reviews are recommended before production use
- Document all governance parameters clearly for participants
- Consider implementing a multi-sig for contract owner functions

## Error Codes Reference

| Error Code | Constant | Description |
|------------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized to perform this action |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u102 | ERR-ALREADY-VOTED | Voter has already cast a vote on this proposal |
| u103 | ERR-VOTING-CLOSED | Voting period has ended |
| u104 | ERR-INSUFFICIENT-FUNDS | Insufficient budget available |
| u105 | ERR-PROPOSAL-NOT-APPROVED | Proposal was not approved by voters |
| u106 | ERR-ALREADY-EXECUTED | Proposal has already been executed |
| u107 | ERR-INVALID-AMOUNT | Invalid amount (must be greater than zero) |
| u108 | ERR-VOTING-STILL-ACTIVE | Voting period has not ended yet |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

Please refer to the LICENSE file in the repository.

## Support

For questions, issues, or feature requests, please open an issue on the GitHub repository.

## Acknowledgments

Built with Clarity for the Stacks blockchain, enabling transparent and democratic budget allocation for communities worldwide.

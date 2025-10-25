# SustainChain

A decentralized environmental responsibility protocol built on the Stacks blockchain that enables communities to propose, vote on, and track green environmental practices through democratic governance.

## Overview

SustainChain is a Clarity smart contract that creates a transparent, incentivized system for environmental action. Users can propose eco-friendly practices, vote on their adoption, and earn reputation for completing approved environmental initiatives. The protocol uses a weighted voting system based on user reputation to ensure quality governance.

## Features

- **Democratic Green Practice Proposals**: Registered users can submit environmental initiatives with impact scores
- **Weighted Voting System**: Vote weight increases with reputation (1x, 2x, or 3x based on reputation tiers)
- **Quorum Requirements**: 20% quorum ensures legitimate community participation
- **Reputation-Based Governance**: Earn reputation through voting, proposing, and completing practices
- **Impact Tracking**: Monitor individual and collective environmental contributions
- **Automated Proposal Execution**: Proposals automatically execute after voting period ends
- **Practice Completion Rewards**: Users earn reputation for completing approved green practices
- **Transparent Vote Recording**: All votes and contributions are permanently recorded on-chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Voting Period**: 1440 blocks (~10 days, assuming 10-minute blocks)
- **Quorum Threshold**: 20% of registered voters
- **Reputation Tiers**:
  - Standard (0-49): 1x voting weight
  - Advanced (50-99): 2x voting weight
  - Expert (100+): 3x voting weight

## Contract Architecture

### Data Structures

**Proposals Map**
- Stores green practice proposals with title, description, category, and impact score
- Tracks voting results and execution status
- Records start and end blocks for voting period

**Voters Map**
- Maintains voter registration status
- Tracks reputation scores
- Records proposal creation and voting history

**Votes Map**
- Records individual votes on proposals
- Stores vote direction (for/against) and weight

**Contributions Map**
- Tracks user environmental contributions
- Maintains total impact score and practice completion count

**Approved Practices Map**
- Stores approved green practices
- Tracks completion count and cumulative impact

### Error Codes

- `u100`: Owner-only operation
- `u101`: Proposal not found
- `u102`: Already voted on proposal
- `u103`: Voting period closed or not started
- `u104`: Unauthorized (not registered)
- `u105`: Proposal already executed
- `u106`: Invalid amount (impact score must be > 0)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) - For blockchain interactions
- Node.js 16+ (optional, for testing frameworks)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/SustainChain.git
cd SustainChain
```

2. Navigate to the contract directory:
```bash
cd SustainChain_contract
```

3. Initialize Clarinet (if not already initialized):
```bash
clarinet integrate
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register as a Voter

Before participating, users must register in the protocol:

```clarity
(contract-call? .SustainChain register-voter)
```

New voters receive an initial reputation score of 10.

### Create a Proposal

Submit a new green practice proposal:

```clarity
(contract-call? .SustainChain create-proposal
    "Community Solar Panel Installation"
    "Install solar panels on public buildings to reduce carbon emissions and provide renewable energy to the community"
    "Renewable Energy"
    u50
)
```

Parameters:
- `title`: String up to 100 characters
- `description`: String up to 500 characters
- `practice-category`: String up to 50 characters (e.g., "Renewable Energy", "Waste Reduction")
- `impact-score`: Positive integer representing environmental impact

### Vote on a Proposal

Cast a weighted vote on an active proposal:

```clarity
(contract-call? .SustainChain vote-on-proposal u1 true)
```

Parameters:
- `proposal-id`: The ID of the proposal
- `vote-for`: `true` for approval, `false` for rejection

Vote weight is automatically calculated based on voter reputation.

### Execute a Proposal

After the voting period ends, anyone can execute the proposal:

```clarity
(contract-call? .SustainChain execute-proposal u1)
```

The proposal is approved if:
- More votes for than against
- Quorum threshold (20%) is met

### Complete an Approved Practice

Record completion of an approved green practice:

```clarity
(contract-call? .SustainChain complete-practice u1)
```

Users earn reputation equal to the practice's impact score.

### Query Functions

Check proposal details:
```clarity
(contract-call? .SustainChain get-proposal u1)
```

View voter information:
```clarity
(contract-call? .SustainChain get-voter-info 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Check voting status:
```clarity
(contract-call? .SustainChain is-voting-active u1)
```

View contributions:
```clarity
(contract-call? .SustainChain get-contribution 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Get total proposal count:
```clarity
(contract-call? .SustainChain get-proposal-count)
```

## Contract Functions Documentation

### Public Functions

#### `register-voter`
Registers the caller as a voter in the protocol.
- **Returns**: `(ok true)` if successful, `(ok false)` if already registered
- **Initial State**: Reputation of 10, enabled to vote and propose

#### `create-proposal`
Creates a new green practice proposal.
- **Parameters**:
  - `title`: (string-ascii 100)
  - `description`: (string-ascii 500)
  - `practice-category`: (string-ascii 50)
  - `impact-score`: uint (must be > 0)
- **Returns**: `(ok proposal-id)` on success
- **Requirements**: Caller must be registered, impact-score > 0

#### `vote-on-proposal`
Casts a weighted vote on an active proposal.
- **Parameters**:
  - `proposal-id`: uint
  - `vote-for`: bool
- **Returns**: `(ok true)` on success
- **Requirements**: Registered voter, proposal active, no previous vote
- **Effects**: Increases voter reputation by 1

#### `execute-proposal`
Executes a proposal after voting period ends.
- **Parameters**: `proposal-id`: uint
- **Returns**: `(ok true)` if approved, `(ok false)` if rejected
- **Requirements**: Voting period ended, not already executed
- **Effects**: Approves proposal if majority + quorum met, rewards proposer with +20 reputation

#### `complete-practice`
Records completion of an approved green practice.
- **Parameters**: `proposal-id`: uint
- **Returns**: `(ok true)` on success
- **Requirements**: Proposal must be approved, caller must be registered
- **Effects**: Increases reputation by impact-score, updates contribution stats

### Read-Only Functions

#### `get-proposal`
Retrieves proposal details by ID.
- **Parameters**: `proposal-id`: uint
- **Returns**: `(ok (some proposal))` or `(ok none)`

#### `get-voter-info`
Retrieves voter information.
- **Parameters**: `voter`: principal
- **Returns**: `(ok (some voter-info))` or `(ok none)`

#### `get-vote`
Retrieves a specific vote record.
- **Parameters**: `proposal-id`: uint, `voter`: principal
- **Returns**: `(ok (some vote))` or `(ok none)`

#### `get-contribution`
Retrieves contribution statistics.
- **Parameters**: `contributor`: principal
- **Returns**: `(ok (some contribution))` or `(ok none)`

#### `get-approved-practice`
Retrieves approved practice details.
- **Parameters**: `proposal-id`: uint
- **Returns**: `(ok (some practice))` or `(ok none)`

#### `get-proposal-count`
Returns total number of proposals created.
- **Returns**: `(ok uint)`

#### `is-voting-active`
Checks if a proposal is currently accepting votes.
- **Parameters**: `proposal-id`: uint
- **Returns**: `(ok true)` if active, `(ok false)` otherwise

### Private Functions

#### `calculate-voting-weight`
Calculates vote weight based on reputation.
- Reputation 0-49: 1x weight
- Reputation 50-99: 2x weight
- Reputation 100+: 3x weight

#### `has-quorum`
Determines if quorum threshold is met.
- Requires 20% of registered voters to participate

## Deployment Guide

### Local Deployment (Clarinet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. The contract is automatically deployed in the console environment

3. Interact with the contract using the console REPL

### Testnet Deployment

1. Configure your testnet account in `settings/Devnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Note the contract address for frontend integration

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Update `settings/Mainnet.toml` with production settings

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on Stacks Explorer

### Post-Deployment Steps

1. Register the deployer as a voter (automatically done during initialization)
2. Create initial proposal examples to demonstrate functionality
3. Document the deployed contract address
4. Update frontend configuration with contract address

## Security Notes

### Access Control
- Only registered voters can create proposals and vote
- Proposal execution is permissionless after voting period
- Contract owner receives initial reputation but has no special privileges

### Validation
- Impact scores must be positive (> 0)
- Duplicate voting is prevented
- Voting restricted to active proposal periods
- Proposals cannot be executed twice

### Reputation System
- Reputation starts at 10 for new voters
- Increased by: voting (+1), completing practices (+impact-score), successful proposals (+20)
- Reputation affects voting weight but not access rights
- Cannot be decreased (no slashing mechanism)

### Known Limitations
- No proposal cancellation mechanism
- Reputation cannot be decreased
- No mechanism to remove malicious voters
- Practice completion is self-reported (honor system)
- No token economics or financial incentives

### Best Practices
- Validate proposal data before submission
- Review proposals thoroughly before voting
- Consider impact scores realistically
- Monitor active proposals regularly
- Complete practices honestly to maintain protocol integrity

### Audit Recommendations
Before production use, consider:
- Third-party security audit
- Formal verification of voting logic
- Economic analysis of reputation system
- Mechanism for handling edge cases
- Integration testing with frontend applications

## Development

### Testing

Create unit tests in the `tests` directory:

```bash
clarinet test
```

### Code Quality

Check contract syntax:
```bash
clarinet check
```

### Local Development Console

```bash
clarinet console
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with clear description

## License

This project is licensed under the MIT License.

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Review existing documentation
- Check Clarity language documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Inspired by the need for transparent, community-driven environmental action.

# WorkerDAO

A decentralized labor democracy platform with cryptographic integrity built on the Stacks blockchain using Clarity smart contracts. WorkerDAO enables workers to participate in democratic decision-making, propose and vote on initiatives, track work contributions, and distribute rewards based on consensus with cryptographic verification.

## Overview

WorkerDAO is a Decentralized Autonomous Organization (DAO) that empowers workers through:

- Democratic governance with reputation-weighted voting
- Transparent work contribution tracking with cryptographic proofs
- Peer-reviewed verification system for contributions
- Treasury management for funding proposals
- Reputation-based incentive mechanisms

## Features

### Member Management
- Open membership system allowing anyone to join the DAO
- Reputation scoring based on verified contributions
- Active member status tracking
- Historical contribution tracking per member

### Democratic Governance
- Proposal creation system supporting multiple types:
  - Funding proposals for resource allocation
  - Member addition proposals
  - Parameter change proposals
- Reputation-weighted voting mechanism
- Configurable voting periods (default: 1440 blocks / ~10 days)
- 51% quorum requirement for proposal passage
- Transparent vote tracking with timestamps

### Work Contribution System
- Submit work contributions with cryptographic proof hashes
- Peer review and verification mechanism
- Value-based reputation rewards
- Immutable contribution records
- Verification audit trail

### Treasury Management
- STX token treasury for DAO funds
- Member contributions to treasury
- Proposal-based fund distribution
- Transparent balance tracking

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Smart Contract Language**: Clarity 3
- **Token Standard**: STX (native Stacks tokens)

### Contract Architecture

#### Data Structures

**Members Map**
```clarity
{
    joined-at: uint,           // Block height when joined
    reputation: uint,          // Reputation score (starts at 10)
    total-contributions: uint, // Aggregate contribution value
    is-active: bool           // Active status
}
```

**Proposals Map**
```clarity
{
    proposer: principal,
    title: string-ascii 100,
    description: string-ascii 500,
    amount: uint,
    recipient: principal,
    votes-for: uint,
    votes-against: uint,
    created-at: uint,
    executed: bool,
    proposal-type: string-ascii 20
}
```

**Contributions Map**
```clarity
{
    description: string-ascii 300,
    value: uint,
    verified: bool,
    verified-by: optional principal,
    timestamp: uint,
    proof-hash: buff 32  // Cryptographic proof
}
```

**Votes Map**
```clarity
{
    vote: bool,      // true = for, false = against
    weight: uint,    // Reputation-based weight
    voted-at: uint   // Block height
}
```

#### Key Parameters
- **Voting Period**: 1440 blocks (approximately 10 days with 10-minute blocks)
- **Quorum Percentage**: 51% required for passage
- **Initial Reputation**: 10 points for new members
- **Owner Initial Reputation**: 100 points

### Error Codes
- `u100`: Owner-only operation
- `u101`: Not a member
- `u102`: Already a member
- `u103`: Proposal not found
- `u104`: Already voted
- `u105`: Proposal expired
- `u106`: Proposal not executed
- `u107`: Insufficient votes
- `u108`: Invalid amount
- `u109`: Proposal already executed

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI
- [Node.js](https://nodejs.org/) v18 or higher (for testing)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd WorkerDAO
```

2. Install dependencies:
```bash
cd WorkerDAO_contract
npm install
```

3. Verify installation:
```bash
clarinet --version
```

### Running Tests

Execute the test suite:
```bash
npm test
```

Run tests with coverage and cost analysis:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Initialize the Contract

The contract owner must initialize the DAO first:

```clarity
(contract-call? .WorkerDAO initialize)
```

### Joining the DAO

Any principal can join the DAO as a member:

```clarity
(contract-call? .WorkerDAO join-dao)
```

### Submitting a Work Contribution

Members can submit work contributions with cryptographic proof:

```clarity
(contract-call? .WorkerDAO submit-contribution
    "Implemented feature X with documentation"
    u1000  ;; Value of contribution
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; Proof hash
)
```

### Verifying a Contribution

Members can verify other members' contributions (peer review):

```clarity
(contract-call? .WorkerDAO verify-contribution
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; Member principal
    u0  ;; Contribution ID
)
```

### Creating a Proposal

Members can create proposals for DAO decisions:

```clarity
(contract-call? .WorkerDAO create-proposal
    "Fund Development of Feature Y"
    "Requesting 5000 STX to develop and deploy feature Y over the next sprint"
    u5000  ;; Amount in microSTX
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; Recipient
    "funding"  ;; Proposal type
)
```

### Voting on Proposals

Members vote with reputation-weighted votes:

```clarity
;; Vote in favor
(contract-call? .WorkerDAO vote-on-proposal u1 true)

;; Vote against
(contract-call? .WorkerDAO vote-on-proposal u1 false)
```

### Executing a Proposal

After the voting period, proposals can be executed if they passed:

```clarity
(contract-call? .WorkerDAO execute-proposal u1)
```

### Contributing to Treasury

Anyone can contribute STX to the DAO treasury:

```clarity
(contract-call? .WorkerDAO contribute-to-treasury u10000)
```

### Reading DAO State

Query member information:
```clarity
(contract-call? .WorkerDAO get-member 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Query proposal details:
```clarity
(contract-call? .WorkerDAO get-proposal u1)
```

Check proposal status:
```clarity
(contract-call? .WorkerDAO get-proposal-status u1)
```

Get treasury balance:
```clarity
(contract-call? .WorkerDAO get-treasury-balance)
```

Get total members:
```clarity
(contract-call? .WorkerDAO get-total-members)
```

## Contract Functions Documentation

### Public Functions

#### initialize
Initializes the contract and adds the deployer as the first member with elevated reputation.
- **Access**: Contract owner only
- **Returns**: `(ok true)` on success
- **Errors**: `err-owner-only`, `err-already-member`

#### join-dao
Allows any principal to join the DAO as a new member.
- **Access**: Public
- **Returns**: `(ok true)` on success
- **Errors**: `err-already-member`
- **Effects**: Increments total members, sets initial reputation to 10

#### submit-contribution
Submit a work contribution with cryptographic proof.
- **Parameters**:
  - `description`: String description (max 300 chars)
  - `value`: Numeric value of contribution
  - `proof-hash`: 32-byte cryptographic proof hash
- **Access**: Active members only
- **Returns**: `(ok contribution-id)`
- **Errors**: `err-not-member`, `err-invalid-amount`

#### verify-contribution
Verify another member's contribution through peer review.
- **Parameters**:
  - `member`: Principal of the member whose contribution to verify
  - `contribution-id`: ID of the contribution to verify
- **Access**: Active members only
- **Returns**: `(ok true)` on success
- **Errors**: `err-not-member`, `err-proposal-not-found`, `err-proposal-already-executed`
- **Effects**: Updates member reputation and total contributions

#### create-proposal
Create a new proposal for DAO voting.
- **Parameters**:
  - `title`: Proposal title (max 100 chars)
  - `description`: Detailed description (max 500 chars)
  - `amount`: Funding amount (0 for non-funding proposals)
  - `recipient`: Principal to receive funds
  - `proposal-type`: Type string ("funding", "member-add", "parameter-change")
- **Access**: Active members only
- **Returns**: `(ok proposal-id)`
- **Errors**: `err-not-member`

#### vote-on-proposal
Cast a reputation-weighted vote on a proposal.
- **Parameters**:
  - `proposal-id`: ID of proposal to vote on
  - `vote-for`: Boolean (true = for, false = against)
- **Access**: Active members only (one vote per member per proposal)
- **Returns**: `(ok true)` on success
- **Errors**: `err-not-member`, `err-proposal-not-found`, `err-already-voted`, `err-proposal-expired`, `err-proposal-already-executed`

#### execute-proposal
Execute a proposal after voting period if it passed.
- **Parameters**:
  - `proposal-id`: ID of proposal to execute
- **Access**: Public (but must meet passage criteria)
- **Returns**: `(ok true)` on success
- **Errors**: `err-proposal-not-found`, `err-proposal-already-executed`, `err-proposal-expired`, `err-insufficient-votes`
- **Conditions**: Voting period must be over, more votes-for than votes-against

#### contribute-to-treasury
Contribute STX tokens to the DAO treasury.
- **Parameters**:
  - `amount`: Amount of STX in microSTX
- **Access**: Public
- **Returns**: `(ok true)` on success
- **Errors**: `err-invalid-amount`
- **Effects**: Transfers STX to contract, updates treasury balance

### Read-Only Functions

#### get-member
Retrieve member information.
- **Parameters**: `member` (principal)
- **Returns**: Optional member data

#### get-proposal
Retrieve proposal details.
- **Parameters**: `proposal-id` (uint)
- **Returns**: Optional proposal data

#### get-vote
Retrieve vote information.
- **Parameters**: `proposal-id` (uint), `voter` (principal)
- **Returns**: Optional vote data

#### get-contribution
Retrieve contribution details.
- **Parameters**: `member` (principal), `contribution-id` (uint)
- **Returns**: Optional contribution data

#### get-total-members
Get the total number of DAO members.
- **Returns**: `(ok uint)`

#### get-proposal-count
Get the total number of proposals created.
- **Returns**: `(ok uint)`

#### get-treasury-balance
Get the current treasury balance in microSTX.
- **Returns**: `(ok uint)`

#### is-member
Check if an address is a DAO member.
- **Parameters**: `address` (principal)
- **Returns**: Boolean

#### get-member-contribution-count
Get the number of contributions submitted by a member.
- **Parameters**: `member` (principal)
- **Returns**: `(ok uint)`

#### get-proposal-status
Calculate the current status of a proposal.
- **Parameters**: `proposal-id` (uint)
- **Returns**: Object with status fields:
  - `is-active`: Whether voting is still open
  - `is-passed`: Whether proposal has more votes for than against
  - `is-executed`: Whether proposal has been executed
  - `votes-for`: Total weighted votes in favor
  - `votes-against`: Total weighted votes against
  - `total-votes`: Sum of all votes

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
cd WorkerDAO_contract
clarinet console
```

2. Deploy and initialize:
```clarity
(contract-call? .WorkerDAO initialize)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p <deployment-plan>
```

3. Initialize the contract:
```bash
clarinet contract-call .WorkerDAO initialize --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Thoroughly test deployment plan on testnet first

4. Deploy to mainnet:
```bash
clarinet deployments apply -p <deployment-plan> --mainnet
```

5. Initialize and verify:
```bash
clarinet contract-call .WorkerDAO initialize --mainnet
```

## Security Considerations

### Cryptographic Integrity
- All work contributions require cryptographic proof hashes (32-byte buffers)
- Proof hashes should be generated off-chain using secure hashing algorithms (SHA-256 recommended)
- Store original proof data off-chain for verification purposes

### Access Controls
- Contract initialization is restricted to contract owner
- Only active members can submit contributions and create proposals
- Voting is limited to one vote per member per proposal
- Proposals can only be executed after voting period expires

### Economic Security
- Reputation-weighted voting prevents Sybil attacks
- New members start with low reputation (10 points)
- Reputation increases only through peer-verified contributions
- Quorum requirement ensures sufficient participation

### Best Practices

1. **Proof Generation**: Generate cryptographic proofs off-chain using secure methods:
   ```javascript
   const crypto = require('crypto');
   const proofHash = crypto.createHash('sha256')
     .update(contributionData)
     .digest();
   ```

2. **Proposal Verification**: Always verify proposal details before voting
   - Check recipient address
   - Verify amount is reasonable
   - Review proposal type and description

3. **Treasury Management**:
   - Monitor treasury balance regularly
   - Implement multi-sig wallets for large treasuries (future enhancement)
   - Audit all executed funding proposals

4. **Member Verification**:
   - Verify contributions thoroughly before approval
   - Check proof hashes against off-chain data
   - Maintain off-chain records for accountability

5. **Voting Period**:
   - Current voting period is 1440 blocks (~10 days)
   - Ensure adequate time for member participation
   - Consider block time variations

### Known Limitations

- No built-in proposal cancellation mechanism
- Voting period is fixed and cannot be adjusted per proposal
- Treasury withdrawals require proposal execution (no emergency withdrawals)
- No built-in dispute resolution mechanism
- Reputation cannot be decreased (only increases through verified contributions)

### Audit Recommendations

Before mainnet deployment, consider:
- Professional smart contract audit
- Economic model validation
- Game theory analysis of reputation system
- Stress testing with high transaction volumes
- Verification of cryptographic proof mechanisms

## License

[Specify your license here]

## Contributing

[Add contribution guidelines here]

## Support

For questions, issues, or feature requests, please [open an issue](https://github.com/your-repo/WorkerDAO/issues) on GitHub.

## Version History

- **v1.0.0** - Initial release
  - Core DAO functionality
  - Member management system
  - Proposal and voting mechanisms
  - Work contribution tracking with cryptographic proofs
  - Treasury management

## Acknowledgments

Built with [Clarinet](https://github.com/hirosystems/clarinet) and the Stacks blockchain ecosystem.

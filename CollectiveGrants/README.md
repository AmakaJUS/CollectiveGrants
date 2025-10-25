# CollectiveGrants 🤝

A participatory budgeting protocol for Stacks that implements quadratic voting to enable transparent and equitable community funding decisions.

## Overview

CollectiveGrants brings democratic decision-making to community resource allocation through quadratic voting mechanics. The protocol ensures that proposals with diverse community backing receive proportionally greater funding matches, creating a system where many small voices matter more than a few large ones.

### Key Features

- **Quadratic Voting Mechanism**: Uses `sqrt(voter_count) * base_amount` to calculate funding matches
- **Session-Based Governance**: Time-bounded voting periods with clear start and end points
- **Transparent Allocation**: All votes and funding calculations are publicly auditable on-chain
- **Unlimited Proposal Support**: Each session can accommodate any number of competing proposals
- **Community Funding Pools**: Open contribution model for collective resource pooling
- **Anti-Gaming Protection**: One vote per proposal per address prevents manipulation

## Core Concepts

### Voting Sessions
Session organizers can launch voting periods with:
- Customizable titles and descriptions
- Configurable duration in blocks
- Independent funding pools for matching

### Proposals
Community members submit proposals featuring:
- Clear titles and detailed information
- Real-time vote tracking
- Automatic funding allocation calculation

### Votes
Participants support proposals by:
- Casting STX-denominated votes
- One vote per proposal per address (sybil resistance)
- All funds locked until session completion

### Quadratic Allocation
The funding formula rewards breadth of support:
- 100 voters = 10x funding multiplier
- 400 voters = 20x funding multiplier
- 10,000 voters = 100x funding multiplier

This ensures a proposal with 100 small votes receives more matching than one with a single large vote.

## Contract Functions

### Launch Voting Session
```clarity
(start-session 
  "Spring 2025 Grants" 
  "Community funding for Q2 initiatives" 
  u1440) ;; ~10 days in blocks
```

### Create Proposal
```clarity
(create-proposal 
  u1 ;; session-key
  "Community Garden Project" 
  "Build a sustainable garden in central park")
```

### Add to Funding Pool
```clarity
(add-to-pool u1 u1000000000) ;; 1000 STX to matching pool
```

### Cast Vote
```clarity
(cast-vote 
  u1 ;; session-key
  u1 ;; proposal-key
  u10000000) ;; 10 STX vote
```

### End Session
```clarity
(end-session u1) ;; Only organizer can execute
```

### Collect Funds
```clarity
(collect-funds u1 u1) ;; Proposal author claims allocation
```

## Read-Only Functions

- `get-voting-session`: Retrieve session information
- `get-proposal`: Get proposal details
- `get-vote`: Query specific vote record
- `get-session-counter`: Get total number of sessions
- `get-proposal-count`: Count proposals in a session
- `calculate-funding-allocation`: Compute matching for a proposal

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-controller-only` | Action restricted to system controller |
| u101 | `err-does-not-exist` | Session or proposal not found |
| u102 | `err-duplicate-entry` | Duplicate entry or completed action |
| u103 | `err-invalid-input` | Invalid parameters provided |
| u104 | `err-session-closed` | Session not accepting votes |
| u105 | `err-session-expired` | Session has ended |
| u106 | `err-already-voted` | Address already voted on this proposal |
| u107 | `err-permission-denied` | Unauthorized operation |

## Security Design

- **Single Vote Enforcement**: Prevents vote manipulation through strict one-vote-per-proposal limits
- **Temporal Boundaries**: Clear opening and closing blocks prevent premature or late actions
- **Organizer Control**: Only session organizers can finalize their sessions
- **Author Claims**: Only proposal authors can collect allocated funds
- **Permanent Records**: All voting data is immutably stored on-chain

## Use Cases

### Municipal Governance
- City budget allocation
- Neighborhood improvement projects
- Public infrastructure decisions

### DAOs and Communities
- Treasury fund distribution
- Protocol upgrade priorities
- Community event funding

### Open Source Ecosystems
- Developer grant programs
- Documentation bounties
- Infrastructure support

### Creative Communities
- Arts funding
- Cultural event sponsorship
- Content creator support

### Academic Institutions
- Research grant allocation
- Student project funding
- Campus improvement initiatives

### Non-Profit Organizations
- Program prioritization
- Grant distribution
- Community initiative selection

## Technical Implementation

### Square Root Calculation
Implements an optimized lookup table for sqrt operations, supporting values up to 1,000,000. This gas-efficient approach maintains accuracy for typical voter counts while minimizing computation costs.

### Funding Allocation Formula
Current implementation: `matching = sqrt(voter_count) * 1_STX`

Production deployments may enhance this to:
- Weight individual vote amounts
- Apply proportional distribution across all proposals
- Implement capital constraints on matching pools
- Add quadratic decay for very large voter counts

### Session Management
Organizers control session lifecycle. For high-value funding pools, consider:
- Multi-signature organizer controls
- DAO-based governance
- Time-locked execution windows
- Community veto mechanisms

## Roadmap

- [ ] Enhanced identity verification integration
- [ ] SIP-010 token support (beyond STX)
- [ ] Advanced quadratic formulas considering vote size
- [ ] Proportional funding pool distribution
- [ ] Milestone-based fund releases
- [ ] Delegation and proxy voting
- [ ] Proposal categories and tags
- [ ] Reputation-weighted voting
- [ ] Mobile wallet integration
- [ ] Analytics dashboard

## Contributing

We welcome community contributions!
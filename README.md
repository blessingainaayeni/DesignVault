# DesignVault

A peer-judged design competition smart contract enabling creative submissions, blind voting, and merit-based winner selection with tokenized prize escrow mechanics on the Stacks blockchain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

DesignVault is a decentralized design competition platform built on Stacks using Clarity smart contracts. It enables organizers to create design competitions with STX prize pools, participants to submit their creative work, and the community to vote on submissions in a fair, blind voting process. The winner is determined by merit through peer votes and can claim their prize directly from the smart contract.

### How It Works

1. **Competition Creation**: An organizer creates a competition with a title, description, and specified durations for submission and voting phases.
2. **Prize Funding**: The organizer (or anyone) funds the competition prize pool with STX tokens.
3. **Submission Phase**: Designers submit their work with a hash (for blind judging) and a URI to their design.
4. **Voting Phase**: Community members vote on submissions by index (blind voting prevents bias).
5. **Finalization**: After voting ends, anyone can finalize the competition to determine the winner.
6. **Prize Claim**: The winner claims their prize from the escrow.

## Features

- **Decentralized Competition Management**: Create and manage design competitions entirely on-chain
- **Tokenized Prize Escrow**: STX prizes are held securely in the smart contract until claimed by the winner
- **Blind Voting System**: Voters cast votes by submission index, reducing bias during the voting phase
- **Multi-Phase Competition Flow**: Automated transitions between submission, voting, and ended phases based on block heights
- **Prevention of Self-Voting**: Participants cannot vote for their own submissions
- **Double Vote Prevention**: Each voter can only vote once per submission
- **Transparent Winner Selection**: Winner is determined by highest vote count with on-chain verification
- **Competition Cancellation**: Organizers can cancel competitions with automatic prize refunds (before any submissions)
- **Voter Participation Tracking**: Track how many votes each participant has cast

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Clarity Version | 3 |
| Contract Version | 1.0.0 |
| Maximum Submissions | 20 per competition |
| Title Max Length | 100 UTF-8 characters |
| Description Max Length | 500 UTF-8 characters |
| Submission URI Max Length | 256 UTF-8 characters |
| Submission Hash | 32-byte buffer |

### Competition Phases

| Phase | Code | Description |
|-------|------|-------------|
| Submission | `u1` | Participants can submit designs |
| Voting | `u2` | Community can vote on submissions |
| Ended | `u3` | Competition is complete, winner can claim prize |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized for this action |
| u101 | ERR-COMPETITION-NOT-FOUND | Competition ID does not exist |
| u102 | ERR-COMPETITION-NOT-ACTIVE | Competition is no longer active |
| u103 | ERR-SUBMISSION-PERIOD-ENDED | Submission deadline has passed |
| u104 | ERR-VOTING-NOT-STARTED | Voting phase has not begun |
| u105 | ERR-VOTING-ENDED | Voting deadline has passed |
| u106 | ERR-ALREADY-SUBMITTED | User has already submitted to this competition |
| u107 | ERR-ALREADY-VOTED | User has already voted for this submission |
| u108 | ERR-CANNOT-VOTE-OWN | Users cannot vote for their own submission |
| u109 | ERR-INVALID-SUBMISSION | Submission index is invalid |
| u110 | ERR-COMPETITION-NOT-ENDED | Competition has not ended yet |
| u111 | ERR-ALREADY-CLAIMED | Prize has already been claimed |
| u112 | ERR-NOT-WINNER | Caller is not the competition winner |
| u113 | ERR-INSUFFICIENT-FUNDS | Insufficient funds for operation |
| u114 | ERR-INVALID-PARAMETERS | Invalid function parameters |
| u115 | ERR-NO-SUBMISSIONS | Competition has no submissions |
| u116 | ERR-TRANSFER-FAILED | STX transfer failed |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v2.0.0 or higher)
- [Node.js](https://nodejs.org/) (v18 or higher, for testing)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-username/DesignVault.git
cd DesignVault
```

2. Navigate to the contract directory:

```bash
cd DesignVault_contract
```

3. Install dependencies and verify the setup:

```bash
clarinet check
```

4. Run the Clarinet console for local testing:

```bash
clarinet console
```

## Usage

### Creating a Competition

```clarity
;; Create a new competition with 100 blocks for submissions and 50 blocks for voting
(contract-call? .DesignVault create-competition
    u"Design Challenge 2024"
    u"Create an innovative logo for our brand"
    u100  ;; submission duration in blocks
    u50   ;; voting duration in blocks
)
```

### Funding a Competition

```clarity
;; Fund competition ID 1 with 1000 STX (1000000000 microSTX)
(contract-call? .DesignVault fund-competition u1 u1000000000)
```

### Submitting a Design

```clarity
;; Submit a design with a hash and URI
(contract-call? .DesignVault submit-design
    u1  ;; competition ID
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; 32-byte hash
    u"ipfs://QmYourDesignHash"  ;; URI to design
)
```

### Casting a Vote

```clarity
;; Vote for submission at index 0 in competition 1
(contract-call? .DesignVault vote u1 u0)
```

### Finalizing a Competition

```clarity
;; Finalize competition 1 to determine the winner
(contract-call? .DesignVault finalize-competition u1)
```

### Claiming a Prize

```clarity
;; Winner claims their prize from competition 1
(contract-call? .DesignVault claim-prize u1)
```

### Querying Competition Data

```clarity
;; Get competition details
(contract-call? .DesignVault get-competition u1)

;; Get current phase of competition
(contract-call? .DesignVault get-phase u1)

;; Check if an address has submitted
(contract-call? .DesignVault has-submitted u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get submission by index
(contract-call? .DesignVault get-submission-by-index u1 u0)

;; Check if user has voted for a submission
(contract-call? .DesignVault has-voted u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u0)

;; Get total competitions created
(contract-call? .DesignVault get-total-competitions)

;; Get competition winner
(contract-call? .DesignVault get-winner u1)
```

## Contract Functions

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-competition` | `title`, `description`, `submission-duration`, `voting-duration` | Creates a new design competition |
| `fund-competition` | `competition-id`, `amount` | Funds the prize pool with STX |
| `submit-design` | `competition-id`, `submission-hash`, `submission-uri` | Submits a design entry |
| `vote` | `competition-id`, `submission-idx` | Casts a vote for a submission |
| `finalize-competition` | `competition-id` | Determines and records the winner |
| `claim-prize` | `competition-id` | Allows winner to claim prize |
| `cancel-competition` | `competition-id` | Cancels competition (organizer only, no submissions) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-competition` | `competition-id` | Competition details tuple |
| `get-phase` | `competition-id` | Current phase (u1, u2, or u3) |
| `get-submission` | `competition-id`, `submitter` | Submission details |
| `get-submission-by-index` | `competition-id`, `index` | Submission details by index |
| `has-voted` | `competition-id`, `voter`, `submission-idx` | Boolean vote status |
| `get-voter-participation` | `competition-id`, `voter` | Number of votes cast |
| `get-total-competitions` | - | Total competitions created |
| `get-submitter-by-index` | `competition-id`, `index` | Submitter principal |
| `has-submitted` | `competition-id`, `submitter` | Boolean submission status |
| `get-winner` | `competition-id` | Winner principal (optional) |

### Data Structures

**Competition Tuple:**
```clarity
{
    organizer: principal,
    title: (string-utf8 100),
    description: (string-utf8 500),
    prize-pool: uint,
    submission-deadline: uint,
    voting-deadline: uint,
    winner: (optional principal),
    winner-claimed: bool,
    submission-count: uint,
    total-votes: uint,
    is-active: bool
}
```

**Submission Tuple:**
```clarity
{
    submission-hash: (buff 32),
    submission-uri: (string-utf8 256),
    vote-count: uint,
    submitted-at: uint
}
```

## Deployment Guide

### Local Development

1. Start the Clarinet console:

```bash
cd DesignVault_contract
clarinet console
```

2. The contract will be automatically deployed to the local simnet environment.

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml` or create a deployment plan:

```bash
clarinet deployments generate --testnet
```

2. Deploy to testnet:

```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Generate a mainnet deployment plan:

```bash
clarinet deployments generate --mainnet
```

2. Review the deployment plan carefully, then apply:

```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Verification

After deployment, verify your contract:

1. Check the contract is deployed using the Stacks Explorer
2. Test read-only functions to ensure proper state initialization
3. Create a test competition on testnet before mainnet deployment

## Security Notes

### Implemented Security Measures

1. **Access Control**: Only competition organizers can cancel their competitions. Only winners can claim prizes.

2. **Double Voting Prevention**: The contract tracks votes per user per submission, preventing any user from voting twice for the same submission.

3. **Self-Voting Prevention**: Submitters cannot vote for their own designs, ensuring fair competition.

4. **Escrow Safety**: Prize funds are held in the contract and can only be released to the verified winner after competition finalization.

5. **Phase Enforcement**: Actions are restricted to appropriate phases (submissions only during submission phase, votes only during voting phase).

6. **Cancellation Restrictions**: Competitions can only be cancelled before any submissions are received, protecting participants.

### Limitations and Considerations

1. **Maximum Submissions**: The winner determination algorithm iterates through a fixed list (20 entries), limiting competitions to 20 submissions maximum.

2. **Tie Handling**: In case of a tie in votes, the first submission with the highest vote count wins (by iteration order).

3. **No Vote Delegation**: Votes cannot be delegated or transferred between users.

4. **Block-Based Timing**: Deadlines are based on Stacks block heights, not wall-clock time. Block times on Stacks can vary.

5. **Finalization Required**: The competition must be explicitly finalized by calling `finalize-competition` before prizes can be claimed.

### Recommendations

- Always verify competition parameters before funding
- Test thoroughly on testnet before mainnet deployment
- Consider the block time variance when setting submission and voting durations
- Store submission hashes securely off-chain for verification purposes
- Use IPFS or similar decentralized storage for submission URIs

## License

This project is open source. Please review the license file for specific terms and conditions.

---

Built with Clarity on Stacks

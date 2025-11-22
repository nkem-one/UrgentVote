# UrgentVote

Time-sensitive voting platform for urgent community decisions and emergency protocols featuring compressed voting windows and oracle-verified crisis legitimacy.

## Overview

UrgentVote is a Clarity smart contract built on the Stacks blockchain that enables communities to make rapid, verifiable decisions during time-sensitive situations. The platform implements severity-based voting windows and integrates oracle verification for high-severity crisis situations, ensuring both speed and legitimacy in emergency governance.

## Features

- **Severity-Based Voting Windows**: Automatic voting duration adjustment based on crisis severity levels
- **Oracle Verification System**: Independent verification of high-severity and critical emergencies
- **Transparent Voting Records**: Immutable on-chain tracking of all votes and participants
- **Voter History Tracking**: Comprehensive participation metrics for community members
- **Duplicate Vote Prevention**: Built-in safeguards against multiple votes from same address
- **Execution Framework**: Structured vote result execution after voting period completion
- **Time-Remaining Queries**: Real-time voting window status checks
- **Multi-Level Severity Classification**: Four-tier crisis categorization system

## Technical Specifications

### Blockchain Details
- **Platform**: Stacks Blockchain
- **Language**: Clarity
- **Version**: 1.0.0

### Severity Levels and Voting Windows

The contract supports four severity levels with corresponding voting durations:

| Severity Level | Code Value | Voting Window | Duration (approx) |
|---------------|------------|---------------|-------------------|
| Low | 1 | 1440 blocks | ~10 days |
| Medium | 2 | 720 blocks | ~5 days |
| High | 3 | 288 blocks | ~48 hours |
| Critical | 4 | 144 blocks | ~24 hours |

Note: Block times are approximate, based on Stacks blockchain average block production (~10 minutes).

### Error Codes

| Error Code | Constant | Description |
|-----------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Unauthorized action attempt |
| u101 | ERR-ALREADY-VOTED | Voter has already cast vote |
| u102 | ERR-VOTE-NOT-FOUND | Vote ID does not exist |
| u103 | ERR-VOTE-EXPIRED | Voting window has closed |
| u104 | ERR-VOTE-NOT-STARTED | Voting has not begun |
| u105 | ERR-INVALID-DURATION | Invalid voting duration |
| u106 | ERR-VOTE-STILL-ACTIVE | Vote execution attempted while active |
| u107 | ERR-NOT-ORACLE | Caller is not authorized oracle |
| u108 | ERR-CRISIS-NOT-VERIFIED | High/Critical vote requires oracle verification |
| u109 | ERR-INVALID-SEVERITY | Severity level out of valid range |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) v16+ (for testing)
- [Stacks Wallet](https://www.hiro.so/wallet) (for deployment and interaction)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd UrgentVote
```

2. Install dependencies:
```bash
cd UrgentVote_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Creating a Vote Proposal

```clarity
;; Create a critical severity vote
(contract-call? .UrgentVote create-vote
    "Emergency Protocol Activation"
    u"Proposal to activate emergency lockdown protocol due to security breach detected in Treasury contract."
    u4)  ;; SEVERITY-CRITICAL

;; Returns: (ok u0) - vote ID
```

### Oracle Crisis Verification

```clarity
;; Oracle verifies the crisis legitimacy
(contract-call? .UrgentVote verify-crisis
    u0  ;; vote-id
    true  ;; verified
    u"Confirmed: Security audit identifies critical vulnerability requiring immediate action")

;; Returns: (ok true)
```

### Casting a Vote

```clarity
;; Vote YES on proposal
(contract-call? .UrgentVote cast-vote
    u0    ;; vote-id
    true) ;; vote-yes

;; Returns: (ok true)
```

### Checking Vote Status

```clarity
;; Get vote information
(contract-call? .UrgentVote get-vote-info u0)

;; Check if vote is currently active
(contract-call? .UrgentVote is-vote-active u0)

;; Get time remaining in blocks
(contract-call? .UrgentVote get-time-remaining u0)

;; Get current results
(contract-call? .UrgentVote get-vote-results u0)
```

### Executing Vote Results

```clarity
;; Execute vote after voting period ends
(contract-call? .UrgentVote execute-vote u0)

;; Returns: (ok {vote-id: u0, passed: true, yes-votes: u15, no-votes: u3, total-voters: u18})
```

## Contract Functions Documentation

### Public Functions

#### `create-vote`
Creates a new urgent vote proposal.

**Parameters:**
- `title` (string-ascii 256) - Vote title
- `description` (string-utf8 1024) - Detailed description
- `severity` (uint) - Severity level (1-4)

**Returns:** `(response uint uint)` - Vote ID on success

**Requirements:**
- Severity must be between 1 and 4

---

#### `verify-crisis`
Oracle verifies the legitimacy of a crisis vote.

**Parameters:**
- `vote-id` (uint) - ID of vote to verify
- `verified` (bool) - Verification status
- `notes` (string-utf8 512) - Verification notes

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be authorized oracle
- Vote must exist

---

#### `cast-vote`
Cast a vote on an active proposal.

**Parameters:**
- `vote-id` (uint) - ID of vote
- `vote-yes` (bool) - true for YES, false for NO

**Returns:** `(response bool uint)`

**Requirements:**
- Vote must be active (within voting window)
- Voter has not already voted
- High/Critical votes require oracle verification

---

#### `execute-vote`
Execute and finalize vote results.

**Parameters:**
- `vote-id` (uint) - ID of vote to execute

**Returns:** `(response {vote-id: uint, passed: bool, yes-votes: uint, no-votes: uint, total-voters: uint} uint)`

**Requirements:**
- Voting period must have ended
- Vote must not have been previously executed

---

#### `set-oracle`
Set the oracle address (contract owner only).

**Parameters:**
- `new-oracle` (principal) - New oracle address

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be contract owner

---

### Read-Only Functions

#### `get-vote-info`
Retrieve complete vote information.

**Parameters:**
- `vote-id` (uint)

**Returns:** `(response (optional vote-data) uint)`

---

#### `get-voter-vote`
Get a specific voter's vote on a proposal.

**Parameters:**
- `vote-id` (uint)
- `voter` (principal)

**Returns:** `(response (optional {vote: bool}) uint)`

---

#### `get-verification-info`
Get oracle verification details for a vote.

**Parameters:**
- `vote-id` (uint)

**Returns:** `(response (optional verification-data) uint)`

---

#### `is-vote-active`
Check if a vote is currently in its voting window.

**Parameters:**
- `vote-id` (uint)

**Returns:** `(response bool uint)`

---

#### `get-vote-results`
Get current vote tallies and results.

**Parameters:**
- `vote-id` (uint)

**Returns:** `(response {yes-votes: uint, no-votes: uint, total-voters: uint, passed: bool, executed: bool} uint)`

---

#### `get-voter-history`
Get participation history for a voter.

**Parameters:**
- `voter` (principal)

**Returns:** `(response (optional {total-votes: uint, last-vote-block: uint}) uint)`

---

#### `get-current-nonce`
Get the current vote nonce (next vote ID).

**Returns:** `(response uint uint)`

---

#### `get-oracle`
Get the current oracle address.

**Returns:** `(response principal uint)`

---

#### `get-time-remaining`
Get remaining blocks in voting window.

**Parameters:**
- `vote-id` (uint)

**Returns:** `(response uint uint)`

---

## Deployment Guide

### Local Deployment (Clarinet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
(contract-call? .UrgentVote set-oracle 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Testnet Deployment

1. Configure Clarinet for testnet:
```bash
clarinet integrate
```

2. Deploy using Clarinet:
```bash
clarinet deployments apply -p testnet
```

3. Verify deployment:
```bash
clarinet deployments check -p testnet
```

### Mainnet Deployment

1. Prepare deployment plan:
```bash
clarinet deployment generate --mainnet
```

2. Review deployment configuration carefully

3. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

4. Set oracle address immediately after deployment:
```clarity
(contract-call? .UrgentVote set-oracle <oracle-principal>)
```

### Post-Deployment Checklist

- [ ] Verify contract deployment on explorer
- [ ] Set oracle address to trusted oracle service
- [ ] Test create-vote function with low severity
- [ ] Verify oracle can successfully verify crises
- [ ] Test complete voting workflow
- [ ] Document contract address and transaction ID
- [ ] Update frontend/integration with contract address

## Security Notes

### Critical Security Considerations

1. **Oracle Security**
   - The oracle address has significant authority to verify crisis legitimacy
   - Only the contract owner can change the oracle address
   - Implement robust oracle selection and monitoring processes
   - Consider multi-signature or DAO-based oracle management

2. **Vote Integrity**
   - Each address can only vote once per proposal
   - Votes are immutable once cast
   - Vote records are permanently stored on-chain
   - No vote modification or deletion is possible

3. **Access Control**
   - Contract owner is set at deployment and cannot be changed
   - Only oracle can verify high/critical severity votes
   - Anyone can create vote proposals
   - Anyone can cast votes on active proposals

4. **Time-Based Vulnerabilities**
   - Voting windows based on block height, not timestamps
   - Block production rate variability may affect actual duration
   - Consider network congestion during critical votes
   - Monitor block times during active critical votes

5. **Verification Requirements**
   - High (level 3) and Critical (level 4) votes REQUIRE oracle verification before accepting votes
   - Low and Medium severity votes do not require verification
   - Unverified high/critical votes will reject all vote attempts

### Best Practices

- **Proposal Creation**: Provide detailed, clear descriptions for all proposals
- **Severity Assignment**: Use appropriate severity levels; reserve Critical for genuine emergencies
- **Oracle Operations**: Implement automated monitoring and rapid response for oracle verification requests
- **Vote Execution**: Execute votes promptly after conclusion to maintain community trust
- **Voter Education**: Ensure community understands severity implications and voting windows

### Known Limitations

- Vote proposals cannot be cancelled once created
- Voting windows cannot be extended after creation
- Vote results cannot be manually overridden
- Oracle verification cannot be revoked once granted
- No built-in quorum requirements (can be added in future versions)

### Audit Recommendations

Before mainnet deployment, consider security audits focusing on:
- Oracle authorization and verification logic
- Vote counting accuracy and overflow protection
- Access control verification
- Time-window boundary conditions
- State transition correctness

## Contributing

Contributions are welcome. Please ensure:
- All tests pass before submitting pull requests
- Code follows Clarity best practices
- Security implications are documented
- Test coverage is maintained or improved

## License

ISC

## Support

For questions, issues, or contributions, please open an issue in the repository.

---

**Disclaimer**: This smart contract handles time-sensitive governance decisions. Thoroughly test and audit before deploying to production environments. Users interact at their own risk.

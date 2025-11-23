# RuleBook

A centralized compliance protocol built on the Stacks blockchain that uses oracle feeds to verify and score regulatory adherence across tokenized industries.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)

## Overview

RuleBook is a Clarity smart contract that provides a decentralized compliance scoring system. It enables organizations to register as entities, define compliance rules, and receive regulatory scores from trusted oracle data sources. The protocol calculates aggregate compliance scores and categorizes entities as "compliant," "warning," or "non-compliant" based on configurable thresholds.

## Features

### Oracle-Based Verification
- Register and manage trusted oracle data sources
- Industry-specific oracle categorization
- Oracle activity tracking and report statistics
- Deactivation capability for compromised oracles

### Compliance Rule Management
- Create custom compliance rules with configurable weights
- Industry-specific rule definitions
- Rule descriptions for documentation
- Rule activation/deactivation controls

### Entity Registration and Tracking
- Self-registration for organizations
- Industry categorization
- Owner-based entity lookup
- Activity status management

### Scoring System
- Individual rule-based scoring (0-100 scale)
- Weighted aggregate score calculation
- Three-tier compliance status:
  - Compliant: Score >= 80
  - Warning: Score >= 50
  - Non-compliant: Score < 50

### Historical Records
- Complete compliance report history
- Timestamped score submissions
- Report count tracking per entity

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Clarity Version | 3 |
| Epoch | Latest |
| Maximum Score | 100 |
| Compliant Threshold | 80 |
| Warning Threshold | 50 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-authorized | Caller not authorized for this action |
| u102 | err-oracle-not-found | Oracle ID does not exist |
| u103 | err-entity-not-found | Entity ID does not exist |
| u104 | err-rule-not-found | Rule ID does not exist |
| u105 | err-invalid-score | Score exceeds maximum allowed value |
| u106 | err-oracle-inactive | Oracle is deactivated |
| u107 | err-rule-inactive | Rule is deactivated |
| u108 | err-already-exists | Oracle or entity already registered |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (for mainnet/testnet deployment)

### Setup

1. Clone the repository:

```bash
git clone <repository-url>
cd RuleBook
```

2. Install Clarinet (if not already installed):

```bash
# macOS
brew install clarinet

# Windows
winget install clarinet

# Linux
curl -L https://github.com/hirosystems/clarinet/releases/download/v2.0.0/clarinet-linux-x64.tar.gz | tar xz
```

3. Navigate to the contract directory:

```bash
cd RuleBook_contract
```

4. Check the contract:

```bash
clarinet check
```

5. Run tests:

```bash
clarinet test
```

## Usage Examples

### Console Testing

Launch the Clarinet console:

```bash
clarinet console
```

### Register an Oracle (Contract Owner Only)

```clarity
(contract-call? .RuleBook register-oracle 'ST1ORACLE... "ChainLink Compliance" "finance")
```

### Register a Compliance Rule (Contract Owner Only)

```clarity
(contract-call? .RuleBook register-rule "KYC Verification" "finance" "Know Your Customer compliance check" u30)
```

### Register an Entity

```clarity
(contract-call? .RuleBook register-entity "Acme Corporation" "finance")
```

### Submit a Compliance Score (Oracle Only)

```clarity
;; As an oracle address
(contract-call? .RuleBook submit-compliance-score u1 u1 u85)
```

### Calculate Aggregate Score

```clarity
(contract-call? .RuleBook calculate-aggregate-score u1 (list u1 u2 u3))
```

### Query Functions

```clarity
;; Get entity details
(contract-call? .RuleBook get-entity u1)

;; Get compliance score for specific rule
(contract-call? .RuleBook get-compliance-score u1 u1)

;; Get aggregate score
(contract-call? .RuleBook get-aggregate-score u1)

;; Check if entity is compliant
(contract-call? .RuleBook is-entity-compliant u1)

;; Check if address is authorized oracle
(contract-call? .RuleBook is-oracle 'ST1ORACLE...)
```

## Contract Functions

### Public Functions

#### Oracle Management

| Function | Parameters | Access | Description |
|----------|------------|--------|-------------|
| `register-oracle` | `oracle-address: principal, name: string-ascii 64, industry: string-ascii 32` | Owner | Register a new trusted oracle |
| `deactivate-oracle` | `oracle-id: uint` | Owner | Deactivate an existing oracle |

#### Rule Management

| Function | Parameters | Access | Description |
|----------|------------|--------|-------------|
| `register-rule` | `name: string-ascii 64, industry: string-ascii 32, description: string-ascii 256, weight: uint` | Owner | Create a new compliance rule |
| `deactivate-rule` | `rule-id: uint` | Owner | Deactivate an existing rule |

#### Entity Management

| Function | Parameters | Access | Description |
|----------|------------|--------|-------------|
| `register-entity` | `name: string-ascii 64, industry: string-ascii 32` | Public | Register as a tracked entity |

#### Scoring Functions

| Function | Parameters | Access | Description |
|----------|------------|--------|-------------|
| `submit-compliance-score` | `entity-id: uint, rule-id: uint, score: uint` | Oracle | Submit a compliance score for an entity |
| `calculate-aggregate-score` | `entity-id: uint, rule-ids: list 20 uint` | Public | Calculate weighted aggregate score |

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-oracle` | `oracle-id: uint` | Oracle details or none | Get oracle information |
| `get-oracle-by-address` | `address: principal` | Oracle details or none | Look up oracle by address |
| `get-rule` | `rule-id: uint` | Rule details or none | Get rule information |
| `get-entity` | `entity-id: uint` | Entity details or none | Get entity information |
| `get-entity-by-owner` | `owner: principal` | Entity details or none | Look up entity by owner |
| `get-compliance-score` | `entity-id: uint, rule-id: uint` | Score data or none | Get specific rule score |
| `get-aggregate-score` | `entity-id: uint` | Aggregate score or none | Get entity aggregate score |
| `get-compliance-report` | `entity-id: uint, report-index: uint` | Report data or none | Get historical report |
| `get-entity-report-count` | `entity-id: uint` | Count object | Get total reports for entity |
| `is-oracle` | `address: principal` | bool | Check if address is active oracle |
| `is-entity-compliant` | `entity-id: uint` | bool | Check if entity meets compliance threshold |
| `get-nonces` | none | Nonce object | Get current ID counters |

## Deployment Guide

### Local Development

1. Test in Clarinet console:

```bash
cd RuleBook_contract
clarinet console
```

2. Run unit tests:

```bash
clarinet test
```

### Testnet Deployment

1. Configure your Stacks wallet and ensure you have testnet STX tokens.

2. Deploy using Clarinet:

```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Or deploy using Stacks CLI:

```bash
stx deploy_contract RuleBook_contract/contracts/RuleBook.clar RuleBook 1000 <your-testnet-address> -t
```

### Mainnet Deployment

1. Ensure thorough testing on testnet first.

2. Generate mainnet deployment plan:

```bash
clarinet deployments generate --mainnet
```

3. Review the deployment costs and configuration.

4. Apply the deployment:

```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. Register trusted oracles:

```clarity
(contract-call? '<deployed-contract-address>.RuleBook register-oracle '<oracle-address> "Oracle Name" "industry")
```

2. Define compliance rules for your use case:

```clarity
(contract-call? '<deployed-contract-address>.RuleBook register-rule "Rule Name" "industry" "Description" u<weight>)
```

3. Share the contract address with entities that need to register.

## Security Notes

### Access Control

- **Contract Owner**: The address that deploys the contract becomes the permanent owner and has exclusive rights to:
  - Register and deactivate oracles
  - Create and deactivate compliance rules

- **Oracles**: Registered oracle addresses can:
  - Submit compliance scores for any entity
  - Only active oracles can submit reports

- **Entities**: Any address can register as an entity (one entity per address)

### Trust Assumptions

1. **Centralized Governance**: The contract owner has significant control over the system. Consider using a multisig for the owner address in production.

2. **Oracle Trust**: The system relies on oracles to submit accurate scores. Implement off-chain verification mechanisms for oracle data quality.

3. **Immutable Owner**: The contract owner cannot be changed after deployment. Plan accordingly.

### Best Practices

1. **Oracle Management**
   - Thoroughly vet oracle providers before registration
   - Monitor oracle activity and report quality
   - Deactivate compromised or unreliable oracles promptly

2. **Rule Configuration**
   - Set appropriate weights to reflect rule importance
   - Use clear, unambiguous rule descriptions
   - Consider industry-specific requirements

3. **Score Verification**
   - Cross-reference scores from multiple oracles when possible
   - Implement off-chain alerting for significant score changes
   - Regular audits of compliance reports

4. **Data Privacy**
   - All data on the blockchain is public
   - Do not store sensitive entity information on-chain
   - Use entity IDs for reference, not personally identifiable information

### Limitations

- Maximum of 20 rules can be evaluated in a single aggregate calculation
- String lengths are limited (names: 64 chars, descriptions: 256 chars, industries: 32 chars)
- Scores are integers from 0 to 100
- No mechanism for updating entity or rule metadata after creation

### Audit Recommendations

Before mainnet deployment:
- Conduct a professional smart contract audit
- Perform comprehensive integration testing
- Test all error conditions and edge cases
- Verify access control for all functions

## License

[Add your license here]

## Contributing

[Add contribution guidelines here]

## Support

[Add support contact information here]

# Green Compliance

A Clarity smart contract for the Stacks blockchain that ensures regulatory compliance for carbon credit transactions across multiple jurisdictions. This contract provides a comprehensive framework for managing cross-border carbon credit trading with built-in compliance verification, regulatory oversight, and transaction tracking.

## Overview

Green Compliance enables carbon credit transactions between registered entities while enforcing jurisdiction-specific rules, compliance scoring, and regulatory verification. The contract supports multi-jurisdiction operations with configurable compliance rules, transaction limits, and role-based access control.

## Features

- **Multi-Jurisdiction Support**: Register and manage multiple regulatory jurisdictions with independent rules and regulators
- **Entity Registration**: Register buyers and sellers of carbon credits with jurisdiction assignment
- **Compliance Scoring**: Track and update compliance scores (0-100) for registered entities
- **Transaction Management**: Submit, track, and verify carbon credit transactions across jurisdictions
- **Compliance Rules Engine**: Configure cross-jurisdiction transaction rules with minimum compliance requirements
- **Role-Based Access Control**: Three-tier permission system (Admin, Regulator, Auditor)
- **Transaction Verification**: Regulatory approval workflow for cross-border transactions
- **Entity Status Management**: Suspend or activate entities based on compliance status
- **Transaction Limits**: Configurable minimum and maximum transaction amounts per jurisdiction
- **Comprehensive Auditing**: Complete transaction history with timestamps and verification records

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Data Structures

#### Jurisdictions
- Jurisdiction ID (10-character ASCII string)
- Name (100-character ASCII string)
- Regulator principal
- Transaction amount limits (min/max)
- Active status flag

#### Entities
- Entity address (principal)
- Name (100-character ASCII string)
- Jurisdiction ID
- Registration block height
- Status (active/suspended/revoked)
- Compliance score (0-100)

#### Transactions
- Transaction ID (auto-incrementing uint)
- From/To principals
- Amount (uint)
- Source and destination jurisdictions
- Timestamp (block height)
- Status (pending/approved/rejected)
- Verifier principal (optional)

#### Compliance Rules
- From/To jurisdiction pair
- Allowed flag
- Verification requirement flag
- Minimum compliance score threshold

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-JURISDICTION-EXISTS | Jurisdiction ID already registered |
| u102 | ERR-JURISDICTION-NOT-FOUND | Jurisdiction ID not found |
| u103 | ERR-INVALID-AMOUNT | Transaction amount is invalid |
| u104 | ERR-COMPLIANCE-CHECK-FAILED | Transaction failed compliance validation |
| u105 | ERR-TRANSACTION-NOT-FOUND | Transaction ID not found |
| u106 | ERR-ENTITY-NOT-REGISTERED | Entity address not registered |
| u107 | ERR-ENTITY-SUSPENDED | Entity is suspended |
| u108 | ERR-JURISDICTION-INACTIVE | Jurisdiction is inactive |
| u109 | ERR-EXCEEDS-LIMIT | Amount exceeds jurisdiction limit |

### Roles

- **ROLE-ADMIN (u1)**: Full system administration capabilities
- **ROLE-REGULATOR (u2)**: Jurisdiction-level regulatory oversight
- **ROLE-AUDITOR (u3)**: Read-only audit access

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- Node.js v16+ (for testing)
- Git

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd green-compliance
```

2. Navigate to the contract directory:
```bash
cd green-compliance_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register a Jurisdiction

```clarity
(contract-call? .green-compliance register-jurisdiction
    "US-CA"
    "California, USA"
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u1000
    u1000000
)
```

### Register an Entity

```clarity
(contract-call? .green-compliance register-entity
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
    "Green Energy Corp"
    "US-CA"
)
```

### Set Compliance Rules Between Jurisdictions

```clarity
(contract-call? .green-compliance set-compliance-rule
    "US-CA"
    "EU-DE"
    true        ;; allowed
    true        ;; requires-verification
    u60         ;; min-compliance-score
)
```

### Submit a Carbon Credit Transaction

```clarity
(contract-call? .green-compliance submit-transaction
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
    u50000
)
```

### Verify a Transaction (Regulator)

```clarity
(contract-call? .green-compliance verify-transaction
    u1          ;; transaction-id
    true        ;; approved
)
```

### Update Entity Compliance Score

```clarity
(contract-call? .green-compliance update-compliance-score
    'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5
    u85
)
```

### Query Functions

```clarity
;; Get jurisdiction details
(contract-call? .green-compliance get-jurisdiction "US-CA")

;; Get entity information
(contract-call? .green-compliance get-entity 'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5)

;; Get transaction details
(contract-call? .green-compliance get-transaction u1)

;; Get compliance rule
(contract-call? .green-compliance get-compliance-rule "US-CA" "EU-DE")

;; Get transaction count
(contract-call? .green-compliance get-transaction-count)
```

## Contract Functions Documentation

### Public Functions (State-Changing)

#### Administrative Functions

**register-jurisdiction**
```clarity
(define-public (register-jurisdiction
    (jurisdiction-id (string-ascii 10))
    (name (string-ascii 100))
    (regulator principal)
    (min-amount uint)
    (max-amount uint))
)
```
Registers a new jurisdiction with transaction limits. Requires ADMIN role.

**update-jurisdiction-status**
```clarity
(define-public (update-jurisdiction-status
    (jurisdiction-id (string-ascii 10))
    (active bool))
)
```
Activates or deactivates a jurisdiction. Requires ADMIN role.

**set-compliance-rule**
```clarity
(define-public (set-compliance-rule
    (from-jurisdiction (string-ascii 10))
    (to-jurisdiction (string-ascii 10))
    (allowed bool)
    (requires-verification bool)
    (min-compliance-score uint))
)
```
Sets compliance rules for transactions between two jurisdictions. Requires ADMIN role.

**assign-role**
```clarity
(define-public (assign-role (user principal) (role uint)))
```
Assigns a role to a user (ADMIN, REGULATOR, or AUDITOR). Requires ADMIN role.

#### Entity Management Functions

**register-entity**
```clarity
(define-public (register-entity
    (entity-address principal)
    (name (string-ascii 100))
    (jurisdiction-id (string-ascii 10)))
)
```
Registers an entity for carbon credit trading. Can be called by ADMIN or the entity itself.

**update-compliance-score**
```clarity
(define-public (update-compliance-score
    (entity-address principal)
    (score uint))
)
```
Updates an entity's compliance score (0-100). Requires ADMIN or REGULATOR role.

**update-entity-status**
```clarity
(define-public (update-entity-status
    (entity-address principal)
    (status (string-ascii 20)))
)
```
Updates entity status (active/suspended/revoked). Requires ADMIN or REGULATOR role.

#### Transaction Functions

**submit-transaction**
```clarity
(define-public (submit-transaction (to principal) (amount uint)))
```
Submits a carbon credit transaction. Validates:
- Both entities are registered and active
- Both jurisdictions are active
- Amount meets jurisdiction limits
- Compliance rules are satisfied
- Entity compliance scores meet requirements

Returns transaction ID on success.

**verify-transaction**
```clarity
(define-public (verify-transaction
    (transaction-id uint)
    (approved bool))
)
```
Approves or rejects a pending transaction. Requires ADMIN or REGULATOR role.

### Read-Only Functions

**is-admin**
```clarity
(define-read-only (is-admin (user principal)))
```
Checks if user has ADMIN role.

**is-regulator**
```clarity
(define-read-only (is-regulator (user principal)))
```
Checks if user has REGULATOR role.

**is-auditor**
```clarity
(define-read-only (is-auditor (user principal)))
```
Checks if user has AUDITOR role.

**get-jurisdiction**
```clarity
(define-read-only (get-jurisdiction (jurisdiction-id (string-ascii 10))))
```
Returns jurisdiction details.

**get-entity**
```clarity
(define-read-only (get-entity (entity-address principal)))
```
Returns entity details.

**get-transaction**
```clarity
(define-read-only (get-transaction (transaction-id uint)))
```
Returns transaction details.

**get-compliance-rule**
```clarity
(define-read-only (get-compliance-rule
    (from-jurisdiction (string-ascii 10))
    (to-jurisdiction (string-ascii 10)))
)
```
Returns compliance rule for jurisdiction pair.

**get-transaction-count**
```clarity
(define-read-only (get-transaction-count))
```
Returns total number of transactions.

**get-contract-owner**
```clarity
(define-read-only (get-contract-owner))
```
Returns contract owner principal.

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .green-compliance get-contract-owner)
```

3. The contract deployer is automatically assigned ADMIN role.

### Testnet Deployment

1. Update `settings/Testnet.toml` with your configuration.

2. Deploy using Clarinet:
```bash
clarinet deployments apply --devnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and test thoroughly on testnet.

2. Update `settings/Mainnet.toml` with production configuration.

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify contract on explorer and perform initial setup:
   - Register jurisdictions
   - Assign regulator roles
   - Configure compliance rules

### Post-Deployment Setup

1. **Register Jurisdictions**: Add all supported regulatory jurisdictions with appropriate transaction limits.

2. **Assign Regulators**: Grant REGULATOR role to jurisdiction oversight principals.

3. **Configure Compliance Rules**: Set up cross-jurisdiction transaction rules and compliance score requirements.

4. **Test Transactions**: Perform test transactions to validate configuration.

## Security Notes

### Access Control

- Contract deployer receives ADMIN role automatically
- Only ADMIN can assign roles to other users
- Role assignments should be carefully managed and audited
- Consider using multi-sig for ADMIN operations in production

### Transaction Validation

- All transactions validate entity registration and active status
- Jurisdiction activity status is checked for both parties
- Compliance scores must meet minimum thresholds
- Transaction amounts are validated against jurisdiction limits
- Default behavior allows transactions when no specific compliance rule exists

### Compliance Considerations

- Compliance scores range from 0-100; new entities default to 50
- Regulators should regularly update compliance scores based on entity behavior
- Suspended entities cannot participate in transactions
- Inactive jurisdictions block all transactions
- Cross-jurisdiction rules can require regulatory verification

### Best Practices

1. **Regular Audits**: Review transaction logs and compliance scores regularly
2. **Score Updates**: Keep entity compliance scores current based on performance
3. **Rule Reviews**: Periodically review and update compliance rules
4. **Status Monitoring**: Monitor entity and jurisdiction status changes
5. **Verification**: Enable verification requirements for high-risk jurisdiction pairs
6. **Limit Configuration**: Set appropriate transaction limits based on jurisdiction regulations
7. **Role Segregation**: Maintain clear separation between ADMIN and REGULATOR roles
8. **Documentation**: Keep detailed records of all administrative actions

### Known Limitations

- Transaction amounts are denominated in abstract units; external systems must handle conversion
- Entity names and jurisdiction IDs have length restrictions (100 and 10 characters respectively)
- No built-in refund or reversal mechanism for approved transactions
- Compliance rules are not automatically enforced by external systems
- The contract does not manage actual carbon credit tokens; it only tracks compliance

### Audit Recommendations

- Implement comprehensive testing for all compliance rule combinations
- Test edge cases for transaction amount limits
- Verify role-based access control under various scenarios
- Review gas costs for complex multi-jurisdiction transactions
- Consider formal verification for critical compliance logic

## License

This project is provided as-is for carbon credit compliance tracking purposes.

## Contributing

Contributions are welcome. Please ensure all changes include appropriate tests and documentation updates.

## Support

For issues, questions, or contributions, please refer to the project repository.

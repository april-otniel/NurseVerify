# NurseVerify

A blockchain-based smart contract system for authenticating nursing credentials and managing continuing education requirements on the Stacks blockchain.

## Description

NurseVerify is a decentralized credentialing system that provides transparent, immutable record-keeping for nursing licenses and continuing education (CE) credits. Built on the Stacks blockchain using Clarity smart contracts, it enables authorized verifiers to register nurse credentials, track CE hours, and manage license renewals with cryptographic verification.

## Features

- **Credential Registration**: Securely register nurse credentials with license details, issue dates, and expiry information
- **Continuing Education Tracking**: Record and verify CE courses with credit hours and certificate hashing
- **License Renewal Management**: Automated validation of CE requirements before license renewal
- **Role-Based Access Control**: Authorized verifiers and contract owner permissions for credential management
- **Credential Verification**: Public read-only functions to verify nurse credentials and CE status
- **Certificate Hashing**: Store cryptographic hashes of CE certificates for tamper-proof verification
- **Comprehensive Status Reporting**: Retrieve complete nurse status including credentials, CE hours, and compliance

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Smart Contract Language**: Clarity
- **Contract Version**: 1.0.0

### Data Structures

#### Nurse Credentials
- License number (ASCII string, max 50 chars)
- License type (RN, LPN, NP, etc.)
- Issue and expiry dates (uint timestamps)
- Issuing authority (ASCII string, max 100 chars)
- Active status (boolean)
- Registered by (principal)

#### CE Records
- Course name (ASCII string, max 200 chars)
- Provider (ASCII string, max 100 chars)
- Credit hours (uint)
- Completion date (uint timestamp)
- Certificate hash (32-byte buffer)
- Verification status (boolean)

### Default Configuration
- **Required CE Hours**: 20 hours per renewal period
- **Initial Authorized Verifier**: Contract deployer

## Installation

### Prerequisites

- Node.js (v18 or higher)
- Clarinet CLI (for local development and testing)
- Stacks Wallet (for mainnet/testnet deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd NurseVerify
```

2. Install dependencies:
```bash
cd NurseVerify_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage report:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Register a New Nurse Credential

```clarity
(contract-call? .NurseVerify register-nurse
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; nurse principal
    "RN123456"                                    ;; license number
    "RN"                                          ;; license type
    u1609459200                                   ;; issue date (timestamp)
    u1704067200                                   ;; expiry date (timestamp)
    "State Nursing Board"                         ;; issuing authority
)
```

### Add a Continuing Education Record

```clarity
(contract-call? .NurseVerify add-ce-record
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; nurse principal
    "Advanced Cardiac Life Support"               ;; course name
    "American Heart Association"                  ;; provider
    u8                                            ;; credit hours
    u1640995200                                   ;; completion date
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; cert hash
)
```

### Verify a CE Record

```clarity
(contract-call? .NurseVerify verify-ce-record
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; nurse principal
    u1                                            ;; CE record ID
)
```

### Renew a License

```clarity
(contract-call? .NurseVerify renew-license
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; nurse principal
    u1735689600                                   ;; new expiry date
)
```

### Check Nurse Status

```clarity
(contract-call? .NurseVerify get-nurse-status
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; nurse principal
)
```

## Contract Functions Documentation

### Public Functions (Write Operations)

#### register-nurse
Registers a new nurse with credential information. Only authorized verifiers can call this function.

**Parameters:**
- `nurse` (principal): The nurse's blockchain address
- `license-number` (string-ascii 50): Unique license identifier
- `license-type` (string-ascii 20): Type of license (RN, LPN, NP, etc.)
- `issue-date` (uint): License issue timestamp
- `expiry-date` (uint): License expiration timestamp
- `issuing-authority` (string-ascii 100): Name of issuing organization

**Returns:** `(ok true)` on success

**Errors:**
- `err-unauthorized` (u103): Caller is not an authorized verifier
- `err-already-exists` (u102): Nurse credential already registered
- `err-invalid-credential` (u104): Expiry date not greater than issue date

#### update-credential-status
Updates the active status of a nurse credential. Only authorized verifiers can call this function.

**Parameters:**
- `nurse` (principal): The nurse's blockchain address
- `active` (bool): New active status

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found` (u101): Nurse credential not found
- `err-unauthorized` (u103): Caller is not an authorized verifier

#### renew-license
Renews a nurse's license after verifying CE requirements are met. Only authorized verifiers can call this function.

**Parameters:**
- `nurse` (principal): The nurse's blockchain address
- `new-expiry-date` (uint): New license expiration timestamp

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found` (u101): Nurse credential not found
- `err-unauthorized` (u103): Caller is not an authorized verifier
- `err-insufficient-credits` (u106): Nurse has not completed required CE hours
- `err-invalid-credential` (u104): New expiry date not greater than current expiry

#### add-ce-record
Adds a continuing education record for a nurse. Can be called by authorized verifiers or the nurse themselves.

**Parameters:**
- `nurse` (principal): The nurse's blockchain address
- `course-name` (string-ascii 200): Name of the CE course
- `provider` (string-ascii 100): CE provider organization
- `credit-hours` (uint): Number of CE credit hours
- `completion-date` (uint): Course completion timestamp
- `certificate-hash` (buff 32): SHA-256 hash of the certificate

**Returns:** `(ok ce-id)` - The ID of the created CE record

**Errors:**
- `err-unauthorized` (u103): Caller is neither an authorized verifier nor the nurse
- `err-not-found` (u101): Nurse credential not found

#### verify-ce-record
Marks a CE record as verified and adds credit hours to the nurse's total. Only authorized verifiers can call this function.

**Parameters:**
- `nurse` (principal): The nurse's blockchain address
- `ce-id` (uint): The CE record ID to verify

**Returns:** `(ok true)` on success

**Errors:**
- `err-unauthorized` (u103): Caller is not an authorized verifier
- `err-not-found` (u101): CE record not found
- `err-already-exists` (u102): CE record already verified

#### set-authorized-verifier
Adds or removes an authorized verifier. Only the contract owner can call this function.

**Parameters:**
- `verifier` (principal): The verifier's blockchain address
- `authorized` (bool): Authorization status

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only` (u100): Caller is not the contract owner

#### set-required-ce-hours
Updates the required CE hours for license renewal. Only the contract owner can call this function.

**Parameters:**
- `hours` (uint): New required CE hours

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only` (u100): Caller is not the contract owner

### Read-Only Functions (Query Operations)

#### get-nurse-credential
Returns the complete credential information for a nurse.

**Parameters:**
- `nurse` (principal): The nurse's blockchain address

**Returns:** `(ok (optional credential-data))`

#### is-credential-valid
Checks if a nurse's credential is currently active.

**Parameters:**
- `nurse` (principal): The nurse's blockchain address

**Returns:** `(ok bool)` - True if active, false otherwise

#### get-ce-record
Retrieves a specific CE record for a nurse.

**Parameters:**
- `nurse` (principal): The nurse's blockchain address
- `ce-id` (uint): The CE record ID

**Returns:** `(ok (optional ce-record-data))`

#### get-total-ce-hours
Returns the total verified CE hours for a nurse.

**Parameters:**
- `nurse` (principal): The nurse's blockchain address

**Returns:** `(ok uint)` - Total CE hours

#### get-ce-count
Returns the total number of CE records for a nurse.

**Parameters:**
- `nurse` (principal): The nurse's blockchain address

**Returns:** `(ok uint)` - Number of CE records

#### is-authorized-verifier
Checks if an address is an authorized verifier.

**Parameters:**
- `verifier` (principal): The verifier's blockchain address

**Returns:** `bool` - True if authorized

#### get-required-ce-hours
Returns the currently required CE hours for renewal.

**Returns:** `(ok uint)` - Required CE hours

#### meets-ce-requirements
Checks if a nurse has completed the required CE hours.

**Parameters:**
- `nurse` (principal): The nurse's blockchain address

**Returns:** `(ok bool)` - True if requirements met

#### get-nurse-status
Returns comprehensive status information for a nurse.

**Parameters:**
- `nurse` (principal): The nurse's blockchain address

**Returns:** `(ok status-object)` containing:
- `credential`: Full credential data
- `total-ce-hours`: Total verified CE hours
- `ce-count`: Number of CE records
- `meets-requirements`: Boolean indicating CE compliance
- `is-valid`: Current active status

## Deployment Guide

### Local Development (Clarinet)

1. Start a local Clarinet console:
```bash
clarinet console
```

2. Deploy the contract in the console:
```clarity
::deploy
```

3. Interact with the contract:
```clarity
(contract-call? .NurseVerify get-required-ce-hours)
```

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Generate a testnet deployment plan:
```bash
clarinet deployment generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployment apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Generate a mainnet deployment plan:
```bash
clarinet deployment generate --mainnet
```

3. Deploy to mainnet:
```bash
clarinet deployment apply -p deployments/default.mainnet-plan.yaml
```

**Important:** Ensure you have sufficient STX tokens for deployment fees and that your wallet is properly configured.

## Security Notes

### Access Control
- **Contract Owner**: Has exclusive rights to add/remove authorized verifiers and modify CE requirements
- **Authorized Verifiers**: Can register nurses, update credentials, verify CE records, and renew licenses
- **Nurses**: Can add their own CE records (pending verification) and query their own status
- **Public**: Can query credential validity and verification status (read-only access)

### Best Practices

1. **Authorization Management**
   - Carefully vet all authorized verifiers before granting permissions
   - Regularly audit the list of authorized verifiers
   - Use multi-signature wallets for contract owner operations in production

2. **Certificate Verification**
   - Always hash certificates with SHA-256 before storing on-chain
   - Verify certificate hashes off-chain before accepting CE records
   - Maintain secure off-chain storage of actual certificate documents

3. **Date Validation**
   - Use block height or reliable timestamp oracles for date validation
   - Implement reasonable buffer periods for license renewals
   - Validate that expiry dates are appropriately far in the future

4. **Data Privacy**
   - Personal identifying information should be stored off-chain
   - Only store necessary credential data on-chain
   - Consider using encryption for sensitive license details

5. **Operational Security**
   - Implement emergency pause functionality in production versions
   - Set up monitoring for suspicious activities
   - Maintain comprehensive audit logs of all credential operations
   - Regular security audits before mainnet deployment

### Known Limitations

- The contract does not automatically expire licenses; external monitoring required
- No built-in mechanism to handle license transfers between states/jurisdictions
- CE hours are cumulative and reset only upon renewal
- Once a CE record is verified, it cannot be unverified

### Audit Recommendations

Before production deployment:
- Conduct a professional smart contract security audit
- Perform comprehensive integration testing with realistic data
- Verify gas costs and optimize for common operations
- Test all error conditions and edge cases
- Implement monitoring and alerting systems

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Requested record not found |
| u102 | err-already-exists | Record already exists |
| u103 | err-unauthorized | Caller lacks required permissions |
| u104 | err-invalid-credential | Invalid credential data |
| u105 | err-expired | Credential has expired |
| u106 | err-insufficient-credits | Insufficient CE hours for renewal |

## License

ISC

## Contributing

Contributions are welcome. Please submit pull requests with comprehensive tests and documentation updates.

## Support

For issues, questions, or contributions, please open an issue in the repository.

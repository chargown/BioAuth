# BioAuth

A decentralized biometric authentication and identity verification protocol built on the Stacks blockchain using Clarity smart contracts. BioAuth provides privacy-preserving identity management through cryptographic hashing, enabling secure authentication without exposing sensitive biometric data on-chain.

## Overview

BioAuth enables users to register their biometric identity using cryptographic hashes, authenticate themselves, and undergo verification by authorized third parties. The protocol maintains privacy by storing only hashed representations of biometric data while providing a robust framework for identity verification and access control.

## Features

- **Privacy-Preserving Registration**: Store biometric identities using cryptographic hashes (32-byte buffers) to protect user privacy
- **Decentralized Authentication**: Users can authenticate using their biometric hash without centralized authority
- **Verification System**: Multi-level verification process with authorized verifiers
- **Session Management**: Time-bound verification sessions with expiration controls
- **Access Control**: Role-based permissions with authorized verifier management
- **Authentication Tracking**: Complete audit trail of authentication attempts and success rates
- **Identity Updates**: Secure mechanism to update biometric hashes with proper authentication
- **Statistics and Metrics**: Track total identities, authentication counts, and verification levels

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Epoch**: Latest
- **Contract Version**: 1.0.0

### Data Structures

#### Identity Record
```clarity
{
    bio-hash: (buff 32),          // Cryptographic hash of biometric data
    registered-at: uint,          // Block height at registration
    verified: bool,               // Verification status
    verification-level: uint,     // Level of verification (0-N)
    last-auth: uint,             // Last authentication block height
    auth-count: uint             // Total successful authentications
}
```

#### Verification Session
```clarity
{
    created-at: uint,            // Session creation block height
    expires-at: uint,            // Session expiration block height
    verified: bool,              // Session verification status
    verifier: principal          // Verifying principal
}
```

#### Authentication Attempt
```clarity
{
    timestamp: uint,             // Attempt block height
    success: bool,               // Attempt outcome
    bio-hash: (buff 32)         // Hash used in attempt
}
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner privileges |
| u101 | err-not-found | Identity or resource not found |
| u102 | err-already-registered | Identity already exists for principal |
| u103 | err-unauthorized | Caller lacks required authorization |
| u104 | err-invalid-hash | Invalid or empty biometric hash |
| u105 | err-verification-failed | Biometric verification did not match |
| u106 | err-expired | Verification session has expired |
| u107 | err-not-verified | Identity has not been verified |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) - For mainnet/testnet deployment
- Node.js (v14 or higher) - For running tests and scripts

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BioAuth
```

2. Navigate to the contract directory:
```bash
cd BioAuth_contract
```

3. Verify the installation:
```bash
clarinet --version
```

4. Check the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Registering an Identity

Register a new biometric identity by providing a 32-byte hash:

```clarity
(contract-call? .BioAuth register-identity 0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef)
```

**Response**: `(ok true)` on success, `(err u102)` if already registered

### Authenticating

Authenticate using your biometric hash:

```clarity
(contract-call? .BioAuth authenticate 0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef)
```

**Response**: `(ok true)` on successful authentication, `(err u105)` if verification fails

### Requesting Verification

Request identity verification with a session ID and duration:

```clarity
;; Request verification with session-id 1, valid for 144 blocks (~24 hours)
(contract-call? .BioAuth request-verification u1 u144)
```

**Response**: `(ok u1)` returns the session ID

### Verifying an Identity (Authorized Verifiers Only)

Authorized verifiers can verify user identities:

```clarity
(contract-call? .BioAuth verify-identity 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1 u5)
```

**Parameters**:
- User principal to verify
- Session ID
- Verification level (uint)

### Updating Biometric Hash

Update your biometric hash after authentication:

```clarity
(contract-call? .BioAuth update-bio-hash
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; old hash
    0xfedcba0987654321fedcba0987654321fedcba0987654321fedcba0987654321) ;; new hash
```

### Querying Identity Information

Get public identity information (bio-hash is not exposed):

```clarity
(contract-call? .BioAuth get-identity-info 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Response**:
```clarity
(ok {
    registered-at: u1000,
    verified: true,
    verification-level: u5,
    last-auth: u1500,
    auth-count: u42
})
```

### Checking Verification Status

```clarity
(contract-call? .BioAuth is-verified 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Response**: `(ok true)` or `(ok false)`

### Getting Statistics

```clarity
;; Get total registered identities
(contract-call? .BioAuth get-total-identities)

;; Get verification threshold
(contract-call? .BioAuth get-verification-threshold)
```

## Contract Functions Documentation

### Public Functions

#### register-identity
```clarity
(define-public (register-identity (bio-hash (buff 32))))
```
Registers a new biometric identity for the caller. The bio-hash must be non-empty and the caller must not already be registered.

**Parameters**:
- `bio-hash`: 32-byte buffer containing the cryptographic hash of biometric data

**Returns**: `(ok true)` or error code

**Errors**: `err-already-registered`, `err-invalid-hash`

---

#### authenticate
```clarity
(define-public (authenticate (bio-hash (buff 32))))
```
Authenticates the caller by verifying their biometric hash matches the registered hash. Updates authentication statistics on success.

**Parameters**:
- `bio-hash`: 32-byte buffer to verify against stored hash

**Returns**: `(ok true)` or error code

**Errors**: `err-not-found`, `err-verification-failed`

---

#### request-verification
```clarity
(define-public (request-verification (session-id uint) (duration uint)))
```
Creates a verification session that can be fulfilled by authorized verifiers.

**Parameters**:
- `session-id`: Unique identifier for the session
- `duration`: Number of blocks until session expires

**Returns**: `(ok session-id)` or error code

**Errors**: `err-not-found`

---

#### verify-identity
```clarity
(define-public (verify-identity (user principal) (session-id uint) (verification-level uint)))
```
Verifies a user's identity and assigns a verification level. Only callable by contract owner or authorized verifiers.

**Parameters**:
- `user`: Principal to verify
- `session-id`: Session identifier
- `verification-level`: Level to assign (higher = more trusted)

**Returns**: `(ok true)` or error code

**Errors**: `err-not-found`, `err-unauthorized`, `err-expired`

---

#### add-verifier
```clarity
(define-public (add-verifier (verifier principal)))
```
Adds a new authorized verifier. Owner-only function.

**Parameters**:
- `verifier`: Principal to authorize

**Returns**: `(ok true)` or error code

**Errors**: `err-owner-only`

---

#### remove-verifier
```clarity
(define-public (remove-verifier (verifier principal)))
```
Removes an authorized verifier. Owner-only function.

**Parameters**:
- `verifier`: Principal to deauthorize

**Returns**: `(ok true)` or error code

**Errors**: `err-owner-only`

---

#### set-verification-threshold
```clarity
(define-public (set-verification-threshold (threshold uint)))
```
Updates the minimum verification threshold. Owner-only function.

**Parameters**:
- `threshold`: New threshold value

**Returns**: `(ok true)` or error code

**Errors**: `err-owner-only`

---

#### update-bio-hash
```clarity
(define-public (update-bio-hash (old-hash (buff 32)) (new-hash (buff 32))))
```
Updates the biometric hash after verifying the old hash. Requires authentication.

**Parameters**:
- `old-hash`: Current biometric hash (for verification)
- `new-hash`: New biometric hash to store

**Returns**: `(ok true)` or error code

**Errors**: `err-not-found`, `err-verification-failed`, `err-invalid-hash`

---

### Read-Only Functions

#### get-identity-info
```clarity
(define-read-only (get-identity-info (user principal)))
```
Retrieves public identity information without exposing the biometric hash.

**Returns**: Identity record (without bio-hash) or error code

---

#### is-verified
```clarity
(define-read-only (is-verified (user principal)))
```
Checks if a user's identity has been verified.

**Returns**: `(ok true)`, `(ok false)`, or error code

---

#### get-verification-level
```clarity
(define-read-only (get-verification-level (user principal)))
```
Gets the verification level assigned to a user.

**Returns**: `(ok uint)` or error code

---

#### is-authorized-verifier
```clarity
(define-read-only (is-authorized-verifier (verifier principal)))
```
Checks if a principal is an authorized verifier.

**Returns**: `(ok true)` or `(ok false)`

---

#### get-total-identities
```clarity
(define-read-only (get-total-identities))
```
Returns the total number of registered identities.

**Returns**: `(ok uint)`

---

#### get-verification-threshold
```clarity
(define-read-only (get-verification-threshold))
```
Returns the current verification threshold.

**Returns**: `(ok uint)`

---

#### get-auth-attempt
```clarity
(define-read-only (get-auth-attempt (user principal) (attempt-id uint)))
```
Retrieves information about a specific authentication attempt.

**Returns**: Attempt record (without bio-hash) or error code

---

#### get-verification-session
```clarity
(define-read-only (get-verification-session (user principal) (session-id uint)))
```
Retrieves information about a verification session.

**Returns**: Session record or error code

---

#### identity-exists
```clarity
(define-read-only (identity-exists (user principal)))
```
Checks if an identity exists for a given principal.

**Returns**: `(ok true)` or `(ok false)`

---

## Deployment Guide

### Local Development (Devnet)

1. Start a local Clarinet console:
```bash
cd BioAuth_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL:
```clarity
;; Contract is automatically deployed
;; Register an identity
(contract-call? .BioAuth register-identity 0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --manifest-path=deployments/default.testnet-plan.yaml
```

3. Verify deployment:
```bash
stacks-cli contract-call <contract-address> BioAuth get-total-identities
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deployments apply --manifest-path=deployments/default.mainnet-plan.yaml
```

4. Verify deployment and initialize:
```bash
# Check contract is deployed
stacks-cli contract-info <contract-address> BioAuth

# Add initial authorized verifiers if needed
stacks-cli contract-call <contract-address> BioAuth add-verifier <verifier-address>
```

### Post-Deployment Configuration

After deployment, the contract owner should:

1. Add authorized verifiers:
```clarity
(contract-call? .BioAuth add-verifier 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

2. Set verification threshold if different from default:
```clarity
(contract-call? .BioAuth set-verification-threshold u3)
```

3. Test the contract with a registration and authentication flow

## Security Notes

### Critical Security Considerations

1. **Hash Generation Off-Chain**:
   - Biometric hashes MUST be generated off-chain using secure cryptographic algorithms (e.g., SHA-256)
   - Never transmit raw biometric data to the blockchain
   - Use salted hashes to prevent rainbow table attacks

2. **Hash Storage**:
   - Only cryptographic hashes are stored on-chain, never raw biometric data
   - Hashes are 32-byte buffers for consistent security
   - Consider using HMAC with a user-specific salt for additional security

3. **Authentication Attempts**:
   - All authentication attempts are logged with timestamps
   - Failed attempts are not explicitly stored but can be inferred from attempt count gaps
   - Consider implementing rate limiting in client applications

4. **Session Management**:
   - Verification sessions expire based on block height
   - Default session duration should be carefully chosen (144 blocks ≈ 24 hours)
   - Expired sessions cannot be used for verification

5. **Access Control**:
   - Contract owner has privileged access to add/remove verifiers
   - Owner principal is set at deployment and cannot be changed
   - Authorized verifiers have significant trust - choose carefully

6. **Privacy Considerations**:
   - Identity information (except bio-hash) is publicly readable
   - Authentication counts and timestamps are public
   - Consider implications of public verification status

7. **Update Security**:
   - Updating biometric hash requires proving ownership of old hash
   - This prevents unauthorized hash updates
   - Users should securely store their hash generation method/salt

### Best Practices

1. **Client Integration**:
   - Implement secure biometric capture on client devices
   - Use hardware security modules (HSM) when available
   - Implement liveness detection to prevent replay attacks

2. **Key Management**:
   - Store hash generation parameters securely
   - Use different salts per user
   - Implement backup and recovery mechanisms

3. **Verification Process**:
   - Require multiple verification levels for high-security operations
   - Implement time-based session expiration
   - Regularly audit authorized verifiers

4. **Monitoring**:
   - Track authentication patterns for anomaly detection
   - Monitor verification session creation and completion rates
   - Alert on unusual authentication patterns

5. **Compliance**:
   - Ensure biometric data handling complies with GDPR, CCPA, and other regulations
   - Implement proper consent mechanisms
   - Provide data deletion mechanisms (users can update hash to effectively "delete" biometric link)

## Architecture Considerations

### Gas Optimization
- Identity lookups use efficient map-get operations
- Batch verification operations when possible
- Consider gas costs for frequent authentication use cases

### Scalability
- Contract stores minimal data per identity
- Authentication attempts are stored in a two-key map for efficient lookup
- Consider pruning old authentication attempts in high-volume scenarios

### Integration Points
- Can be integrated with other identity verification protocols
- Compatible with multi-signature schemes
- Supports integration with KYC/AML providers as authorized verifiers

## License

This project is licensed under the terms specified in the repository. Please ensure compliance with biometric data regulations in your jurisdiction.

## Support and Contribution

For issues, questions, or contributions, please refer to the project repository.

---

**Disclaimer**: This smart contract handles sensitive identity data. Always conduct thorough security audits before deploying to production environments. The developers are not responsible for any misuse or security breaches resulting from improper implementation or deployment.

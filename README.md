# secretKey

A time-locked, multi-signature smart contract for managing access tokens to confidential trade secret documents on the Stacks blockchain. This contract provides on-chain cryptographic controls with time-locks and multi-signature requirements to ensure secure, auditable access to sensitive information.

## Overview

The secretKey contract implements a sophisticated access control mechanism that combines multiple security layers:

- **Time-locked access**: Documents can be configured with time-locks that prevent access until a specific block height
- **Multi-signature approval**: Access requests require approval from multiple authorized signers before being granted
- **Expiry management**: Both documents and access tokens can have expiration timestamps
- **Cryptographic verification**: Documents are identified by their cryptographic hash (SHA-256)
- **On-chain audit trail**: All access requests, signatures, and token usage are recorded on-chain

## Features

- **Document Registration**: Register confidential documents with cryptographic hashes and access control policies
- **Flexible Multi-Signature Scheme**: Configure custom signature thresholds for each document (e.g., 3-of-5, 2-of-3)
- **Time-Lock Protection**: Prevent access to documents until a specified block height is reached
- **Access Request Workflow**: Users request access, authorized signers approve, and tokens are automatically granted when threshold is met
- **Token-Based Access**: Granted access tokens with configurable expiration times
- **Access Tracking**: Monitor how many times each token has been used
- **Dynamic Signer Management**: Add or remove authorized signers for active documents
- **Revocation Capability**: Document owners can revoke access tokens at any time
- **Document Lifecycle Management**: Deactivate documents to prevent new access requests

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Contract Name**: secretKey
- **Version**: 1.0.0
- **Maximum Signers per Document**: 10

### Data Structures

#### Documents
Each document contains:
- `document-hash`: 32-byte cryptographic hash (e.g., SHA-256)
- `owner`: Principal who registered the document
- `required-signatures`: Number of signatures needed to grant access
- `time-lock`: Block height before which access cannot be granted
- `expiry`: Block height after which document becomes inactive (0 for no expiry)
- `created-at`: Block height when document was registered
- `is-active`: Whether the document is currently active

#### Access Requests
Each access request tracks:
- `requester`: Principal requesting access
- `signatures-count`: Current number of approving signatures
- `granted`: Whether access has been granted
- `requested-at`: Block height when request was created
- `expires-at`: Block height when granted token will expire

#### Access Tokens
Each access token contains:
- `granted-at`: Block height when access was granted
- `expires-at`: Block height when token expires
- `access-count`: Number of times the token has been used

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.5.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd secretKey
```

2. Navigate to the contract directory:
```bash
cd secretKey_contract
```

3. Install dependencies (if using Node.js for testing):
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Registering a Document

Register a new confidential document with multi-signature requirements:

```clarity
(contract-call? .secretKey register-document
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; document hash
  u3                                                                     ;; require 3 signatures
  u1000                                                                  ;; time-lock at block 1000
  u0                                                                     ;; no expiry (0)
  (list 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM      ;; authorized signers
        'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
        'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC
        'ST2NEB84ASENDXKYGJPQW86YXQCEFEX2ZQPG87ND
        'ST2REHHS5J3CERCRBEPMGH7921Q6PYKAADT7JP2VB)
)
```

### Requesting Access

Request access to a document:

```clarity
(contract-call? .secretKey request-access
  u0      ;; document-id
  u144    ;; access duration in blocks (approximately 1 day)
)
;; Returns: (ok u0)  ;; request-id
```

### Signing an Access Request

Authorized signers approve access requests:

```clarity
;; First signer approves
(contract-call? .secretKey sign-access-request
  u0  ;; document-id
  u0  ;; request-id
)
;; Returns: (ok false)  ;; threshold not yet met

;; Second signer approves
(contract-call? .secretKey sign-access-request
  u0  ;; document-id
  u0  ;; request-id
)
;; Returns: (ok false)  ;; threshold not yet met

;; Third signer approves (threshold met)
(contract-call? .secretKey sign-access-request
  u0  ;; document-id
  u0  ;; request-id
)
;; Returns: (ok true)  ;; access granted automatically
```

### Using an Access Token

Once granted, the requester can use their access token:

```clarity
(contract-call? .secretKey use-access-token
  u0  ;; document-id
)
;; Returns: (ok u1)  ;; access count after use
```

### Checking Token Validity

Verify if a token is still valid:

```clarity
(contract-call? .secretKey is-token-valid
  u0                                              ;; document-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM   ;; holder principal
)
;; Returns: true or false
```

### Managing Authorized Signers

Add a new authorized signer:

```clarity
(contract-call? .secretKey add-authorized-signer
  u0                                              ;; document-id
  'ST3NBRSFKX28FQ2ZJ1MAKX58HKHSDGNV5N7R21XCP   ;; new signer
)
```

Remove an authorized signer:

```clarity
(contract-call? .secretKey remove-authorized-signer
  u0                                              ;; document-id
  'ST3NBRSFKX28FQ2ZJ1MAKX58HKHSDGNV5N7R21XCP   ;; signer to remove
)
```

### Revoking Access

Document owner can revoke access at any time:

```clarity
(contract-call? .secretKey revoke-access
  u0                                              ;; document-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM   ;; holder to revoke
)
```

### Deactivating a Document

Deactivate a document to prevent new access requests:

```clarity
(contract-call? .secretKey deactivate-document
  u0  ;; document-id
)
```

## Contract Functions Documentation

### Public Functions

#### register-document
```clarity
(define-public (register-document
  (document-hash (buff 32))
  (required-signatures uint)
  (time-lock uint)
  (expiry uint)
  (authorized-signers (list 10 principal))
))
```
Registers a new confidential document. Only callable by contract owner.

**Parameters:**
- `document-hash`: 32-byte cryptographic hash of the document
- `required-signatures`: Number of signatures required to grant access
- `time-lock`: Block height before which access cannot be granted
- `expiry`: Block height when document expires (0 for no expiry)
- `authorized-signers`: List of principals authorized to sign access requests

**Returns:** `(ok document-id)` or error

**Errors:**
- `err-owner-only (u100)`: Caller is not contract owner
- `err-invalid-threshold (u108)`: Invalid signature threshold
- `err-time-locked (u105)`: Time-lock is in the past

#### request-access
```clarity
(define-public (request-access
  (document-id uint)
  (access-duration uint)
))
```
Request access to a document. Creates a new access request that requires multi-signature approval.

**Parameters:**
- `document-id`: ID of the document to access
- `access-duration`: Duration in blocks that the access token will be valid

**Returns:** `(ok request-id)` or error

**Errors:**
- `err-document-not-found (u102)`: Document does not exist
- `err-expired (u106)`: Document is expired or inactive
- `err-time-locked (u105)`: Time-lock has not yet passed

#### sign-access-request
```clarity
(define-public (sign-access-request
  (document-id uint)
  (request-id uint)
))
```
Sign an access request. When the signature threshold is met, access is automatically granted.

**Parameters:**
- `document-id`: ID of the document
- `request-id`: ID of the access request

**Returns:** `(ok true)` if access granted, `(ok false)` if more signatures needed, or error

**Errors:**
- `err-not-authorized (u101)`: Caller is not an authorized signer
- `err-already-signed (u107)`: Caller has already signed this request
- `err-document-not-found (u102)`: Document or request not found
- `err-already-exists (u103)`: Access already granted
- `err-expired (u106)`: Document is inactive

#### use-access-token
```clarity
(define-public (use-access-token
  (document-id uint)
))
```
Use an access token and increment the access count.

**Parameters:**
- `document-id`: ID of the document to access

**Returns:** `(ok access-count)` or error

**Errors:**
- `err-not-authorized (u101)`: Caller does not have an access token
- `err-expired (u106)`: Token or document has expired

#### add-authorized-signer
```clarity
(define-public (add-authorized-signer
  (document-id uint)
  (signer principal)
))
```
Add a new authorized signer to a document. Only callable by document owner.

**Parameters:**
- `document-id`: ID of the document
- `signer`: Principal to authorize

**Returns:** `(ok true)` or error

**Errors:**
- `err-document-not-found (u102)`: Document does not exist
- `err-not-authorized (u101)`: Caller is not document owner
- `err-expired (u106)`: Document is inactive
- `err-already-exists (u103)`: Signer is already authorized

#### remove-authorized-signer
```clarity
(define-public (remove-authorized-signer
  (document-id uint)
  (signer principal)
))
```
Remove an authorized signer from a document. Only callable by document owner.

**Parameters:**
- `document-id`: ID of the document
- `signer`: Principal to remove

**Returns:** `(ok true)` or error

**Errors:**
- `err-document-not-found (u102)`: Document does not exist
- `err-not-authorized (u101)`: Caller is not document owner
- `err-not-signer (u109)`: Principal is not an authorized signer

#### revoke-access
```clarity
(define-public (revoke-access
  (document-id uint)
  (holder principal)
))
```
Revoke an access token. Only callable by document owner.

**Parameters:**
- `document-id`: ID of the document
- `holder`: Principal whose access to revoke

**Returns:** `(ok true)` or error

**Errors:**
- `err-document-not-found (u102)`: Document does not exist
- `err-not-authorized (u101)`: Caller is not document owner

#### deactivate-document
```clarity
(define-public (deactivate-document
  (document-id uint)
))
```
Deactivate a document, preventing new access requests. Only callable by document owner.

**Parameters:**
- `document-id`: ID of the document

**Returns:** `(ok true)` or error

**Errors:**
- `err-document-not-found (u102)`: Document does not exist
- `err-not-authorized (u101)`: Caller is not document owner

### Read-Only Functions

#### get-document-info
```clarity
(define-read-only (get-document-info (document-id uint)))
```
Retrieve complete document information.

**Returns:** Document metadata or `none`

#### check-signer-authorization
```clarity
(define-read-only (check-signer-authorization (document-id uint) (signer principal)))
```
Check if a principal is an authorized signer for a document.

**Returns:** `true` or `false`

#### get-access-request
```clarity
(define-read-only (get-access-request (document-id uint) (request-id uint)))
```
Retrieve access request details.

**Returns:** Access request data or `none`

#### has-signed-request
```clarity
(define-read-only (has-signed-request (document-id uint) (request-id uint) (signer principal)))
```
Check if a signer has already signed a specific access request.

**Returns:** `true` or `false`

#### get-access-token
```clarity
(define-read-only (get-access-token (document-id uint) (holder principal)))
```
Retrieve access token information for a holder.

**Returns:** Access token data or `none`

#### is-token-valid
```clarity
(define-read-only (is-token-valid (document-id uint) (holder principal)))
```
Check if an access token is currently valid (not expired).

**Returns:** `true` or `false`

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment

After deployment, note the contract address and update your application configuration:

```
Contract Address: <deployer-address>.secretKey
```

## Security Notes

### Access Control

- **Contract Owner**: Only the contract owner (deployer) can register new documents. This is enforced by the `err-owner-only` check.
- **Document Owner**: Each document has an owner who can manage authorized signers, revoke access tokens, and deactivate the document.
- **Authorized Signers**: Only principals explicitly added as authorized signers can approve access requests.

### Time-Lock Mechanism

The time-lock feature prevents access before a specified block height. This is useful for:
- Scheduled document releases
- Embargo periods for sensitive information
- Coordinated access across multiple parties

Ensure time-lock values are set to future block heights. The contract validates that `time-lock >= current-block-height`.

### Expiry Considerations

Both documents and access tokens can expire:
- **Document expiry**: Set `expiry` to `u0` for no expiration, or specify a block height
- **Token expiry**: Determined by `access-duration` parameter in the access request
- Expired tokens cannot be used, even if the document is still active
- Expired documents cannot receive new access requests

### Multi-Signature Threshold

Choose signature thresholds carefully:
- **Too low**: Reduces security, single point of failure
- **Too high**: May prevent legitimate access if signers are unavailable
- **Best practice**: Use 2-of-3 or 3-of-5 schemes for balance

The contract enforces that `required-signatures <= number-of-authorized-signers`.

### Best Practices

1. **Document Hashing**: Use cryptographically secure hash functions (SHA-256) for document hashes
2. **Signer Distribution**: Distribute signing authority across independent parties to prevent collusion
3. **Access Duration**: Set reasonable access durations based on use case (shorter is more secure)
4. **Regular Audits**: Monitor access token usage counts to detect anomalies
5. **Revocation Strategy**: Establish clear policies for when to revoke access
6. **Key Management**: Ensure authorized signers maintain secure key management practices
7. **Block Height Planning**: Account for block production rate (~10 minutes on Stacks) when setting time-locks and expiries

### Potential Risks

- **Signer Collusion**: If required signers collude, they can grant unauthorized access
- **Lost Keys**: If authorized signers lose their keys, access requests may be blocked
- **Time-Lock Miscalculation**: Incorrect block height calculations may cause unintended delays
- **No Token Transfer**: Access tokens are non-transferable and bound to the requester's principal
- **On-Chain Data**: Document hashes and access patterns are publicly visible on the blockchain

### Audit Recommendations

Before production use:
1. Conduct a professional smart contract audit
2. Perform comprehensive integration testing
3. Test multi-signature workflows with various threshold combinations
4. Verify time-lock behavior across block boundaries
5. Test edge cases (expiry, revocation, deactivation)
6. Validate gas costs for operations at scale

## License

This project is provided as-is for use with confidential document management on the Stacks blockchain.

## Support

For issues, questions, or contributions, please refer to the project repository.

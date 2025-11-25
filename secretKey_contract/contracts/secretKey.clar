;; title: secretKey
;; version: 1.0.0
;; summary: Time-locked, multi-signature access control for confidential trade secret documents
;; description: This contract manages access tokens for confidential documents using on-chain
;;              cryptographic controls with time-locks and multi-signature requirements.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-document-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-signatures (err u104))
(define-constant err-time-locked (err u105))
(define-constant err-expired (err u106))
(define-constant err-already-signed (err u107))
(define-constant err-invalid-threshold (err u108))
(define-constant err-not-signer (err u109))

;; Data Variables
(define-data-var document-nonce uint u0)

;; Data Maps

;; Document metadata storage
(define-map documents
  { document-id: uint }
  {
    document-hash: (buff 32),
    owner: principal,
    required-signatures: uint,
    time-lock: uint,
    expiry: uint,
    created-at: uint,
    is-active: bool
  }
)

;; Authorized signers for each document
(define-map document-signers
  { document-id: uint, signer: principal }
  { is-authorized: bool }
)

;; Track signatures for access requests
(define-map access-requests
  { document-id: uint, request-id: uint }
  {
    requester: principal,
    signatures-count: uint,
    granted: bool,
    requested-at: uint,
    expires-at: uint
  }
)

;; Track individual signatures on access requests
(define-map request-signatures
  { document-id: uint, request-id: uint, signer: principal }
  { signed: bool, signed-at: uint }
)

;; Request nonce per document
(define-map document-request-nonce
  { document-id: uint }
  { nonce: uint }
)

;; Access tokens granted
(define-map access-tokens
  { document-id: uint, holder: principal }
  {
    granted-at: uint,
    expires-at: uint,
    access-count: uint
  }
)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Check if principal is authorized signer for document
(define-private (is-authorized-signer (document-id uint) (signer principal))
  (default-to false
    (get is-authorized
      (map-get? document-signers { document-id: document-id, signer: signer })
    )
  )
)

;; Check if document exists
(define-private (document-exists (document-id uint))
  (is-some (map-get? documents { document-id: document-id }))
)

;; Check if time-lock has passed
(define-private (is-time-lock-passed (document-id uint))
  (match (map-get? documents { document-id: document-id })
    doc (>= stacks-block-height (get time-lock doc))
    false
  )
)

;; Check if document is expired
(define-private (is-document-expired (document-id uint))
  (match (map-get? documents { document-id: document-id })
    doc (and (> (get expiry doc) u0) (>= stacks-block-height (get expiry doc)))
    false
  )
)

;; Get next request ID for a document
(define-private (get-next-request-id (document-id uint))
  (let
    (
      (current-nonce (default-to u0
        (get nonce (map-get? document-request-nonce { document-id: document-id }))
      ))
    )
    (map-set document-request-nonce
      { document-id: document-id }
      { nonce: (+ current-nonce u1) }
    )
    current-nonce
  )
)

;; Read-Only Functions

;; Get document information
(define-read-only (get-document-info (document-id uint))
  (map-get? documents { document-id: document-id })
)

;; Check if principal is authorized signer
(define-read-only (check-signer-authorization (document-id uint) (signer principal))
  (is-authorized-signer document-id signer)
)

;; Get access request details
(define-read-only (get-access-request (document-id uint) (request-id uint))
  (map-get? access-requests { document-id: document-id, request-id: request-id })
)

;; Check if signer has signed a request
(define-read-only (has-signed-request (document-id uint) (request-id uint) (signer principal))
  (default-to false
    (get signed
      (map-get? request-signatures
        { document-id: document-id, request-id: request-id, signer: signer }
      )
    )
  )
)

;; Get access token information
(define-read-only (get-access-token (document-id uint) (holder principal))
  (map-get? access-tokens { document-id: document-id, holder: holder })
)

;; Check if access token is valid
(define-read-only (is-token-valid (document-id uint) (holder principal))
  (match (map-get? access-tokens { document-id: document-id, holder: holder })
    token (< stacks-block-height (get expires-at token))
    false
  )
)

;; Public Functions

;; Register a new confidential document
(define-public (register-document
    (document-hash (buff 32))
    (required-signatures uint)
    (time-lock uint)
    (expiry uint)
    (authorized-signers (list 10 principal))
  )
  (let
    (
      (document-id (var-get document-nonce))
    )
    ;; Validations
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> required-signatures u0) err-invalid-threshold)
    (asserts! (<= required-signatures (len authorized-signers)) err-invalid-threshold)
    (asserts! (>= time-lock stacks-block-height) err-time-locked)

    ;; Create document
    (map-set documents
      { document-id: document-id }
      {
        document-hash: document-hash,
        owner: tx-sender,
        required-signatures: required-signatures,
        time-lock: time-lock,
        expiry: expiry,
        created-at: stacks-block-height,
        is-active: true
      }
    )

    ;; Register authorized signers
    (map register-signer-internal (list document-id document-id document-id document-id document-id document-id document-id document-id document-id document-id) authorized-signers)

    ;; Increment document nonce
    (var-set document-nonce (+ document-id u1))

    (ok document-id)
  )
)

;; Helper function to register signers
(define-private (register-signer-internal (document-id uint) (signer principal))
  (begin
    (map-set document-signers
      { document-id: document-id, signer: signer }
      { is-authorized: true }
    )
    true
  )
)

;; Add authorized signer to existing document
(define-public (add-authorized-signer (document-id uint) (signer principal))
  (let
    (
      (doc (unwrap! (map-get? documents { document-id: document-id }) err-document-not-found))
    )
    (asserts! (is-eq tx-sender (get owner doc)) err-not-authorized)
    (asserts! (get is-active doc) err-expired)
    (asserts! (not (is-authorized-signer document-id signer)) err-already-exists)

    (map-set document-signers
      { document-id: document-id, signer: signer }
      { is-authorized: true }
    )

    (ok true)
  )
)

;; Remove authorized signer
(define-public (remove-authorized-signer (document-id uint) (signer principal))
  (let
    (
      (doc (unwrap! (map-get? documents { document-id: document-id }) err-document-not-found))
    )
    (asserts! (is-eq tx-sender (get owner doc)) err-not-authorized)
    (asserts! (is-authorized-signer document-id signer) err-not-signer)

    (map-set document-signers
      { document-id: document-id, signer: signer }
      { is-authorized: false }
    )

    (ok true)
  )
)

;; Request access to a document
(define-public (request-access (document-id uint) (access-duration uint))
  (let
    (
      (doc (unwrap! (map-get? documents { document-id: document-id }) err-document-not-found))
      (request-id (get-next-request-id document-id))
    )
    ;; Validations
    (asserts! (get is-active doc) err-expired)
    (asserts! (not (is-document-expired document-id)) err-expired)
    (asserts! (is-time-lock-passed document-id) err-time-locked)

    ;; Create access request
    (map-set access-requests
      { document-id: document-id, request-id: request-id }
      {
        requester: tx-sender,
        signatures-count: u0,
        granted: false,
        requested-at: stacks-block-height,
        expires-at: (+ stacks-block-height access-duration)
      }
    )

    (ok request-id)
  )
)

;; Sign an access request (multi-sig approval)
(define-public (sign-access-request (document-id uint) (request-id uint))
  (let
    (
      (doc (unwrap! (map-get? documents { document-id: document-id }) err-document-not-found))
      (request (unwrap! (map-get? access-requests { document-id: document-id, request-id: request-id }) err-document-not-found))
      (already-signed (has-signed-request document-id request-id tx-sender))
    )
    ;; Validations
    (asserts! (is-authorized-signer document-id tx-sender) err-not-authorized)
    (asserts! (not already-signed) err-already-signed)
    (asserts! (not (get granted request)) err-already-exists)
    (asserts! (get is-active doc) err-expired)

    ;; Record signature
    (map-set request-signatures
      { document-id: document-id, request-id: request-id, signer: tx-sender }
      { signed: true, signed-at: stacks-block-height }
    )

    ;; Update signature count
    (let
      (
        (new-count (+ (get signatures-count request) u1))
      )
      (map-set access-requests
        { document-id: document-id, request-id: request-id }
        (merge request { signatures-count: new-count })
      )

      ;; If threshold reached, grant access
      (if (>= new-count (get required-signatures doc))
        (grant-access-internal document-id request-id (get requester request) (get expires-at request))
        (ok false)
      )
    )
  )
)

;; Internal function to grant access
(define-private (grant-access-internal (document-id uint) (request-id uint) (requester principal) (expires-at uint))
  (begin
    ;; Mark request as granted
    (map-set access-requests
      { document-id: document-id, request-id: request-id }
      (merge (unwrap-panic (map-get? access-requests { document-id: document-id, request-id: request-id }))
        { granted: true }
      )
    )

    ;; Issue access token
    (map-set access-tokens
      { document-id: document-id, holder: requester }
      {
        granted-at: stacks-block-height,
        expires-at: expires-at,
        access-count: u0
      }
    )

    (ok true)
  )
)

;; Use access token (increment access count)
(define-public (use-access-token (document-id uint))
  (let
    (
      (token (unwrap! (map-get? access-tokens { document-id: document-id, holder: tx-sender }) err-not-authorized))
    )
    ;; Check token validity
    (asserts! (< stacks-block-height (get expires-at token)) err-expired)
    (asserts! (not (is-document-expired document-id)) err-expired)

    ;; Increment access count
    (map-set access-tokens
      { document-id: document-id, holder: tx-sender }
      (merge token { access-count: (+ (get access-count token) u1) })
    )

    (ok (+ (get access-count token) u1))
  )
)

;; Revoke access token
(define-public (revoke-access (document-id uint) (holder principal))
  (let
    (
      (doc (unwrap! (map-get? documents { document-id: document-id }) err-document-not-found))
    )
    (asserts! (is-eq tx-sender (get owner doc)) err-not-authorized)

    (map-delete access-tokens { document-id: document-id, holder: holder })

    (ok true)
  )
)

;; Deactivate document
(define-public (deactivate-document (document-id uint))
  (let
    (
      (doc (unwrap! (map-get? documents { document-id: document-id }) err-document-not-found))
    )
    (asserts! (is-eq tx-sender (get owner doc)) err-not-authorized)

    (map-set documents
      { document-id: document-id }
      (merge doc { is-active: false })
    )

    (ok true)
  )
)

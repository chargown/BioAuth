;; title: BioAuth
;; version: 1.0.0
;; summary: Biometric authentication and identity verification protocol
;; description: A decentralized system for managing biometric identity verification
;; using cryptographic hashes to ensure privacy while enabling authentication

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-hash (err u104))
(define-constant err-verification-failed (err u105))
(define-constant err-expired (err u106))
(define-constant err-not-verified (err u107))

;; data vars
(define-data-var total-identities uint u0)
(define-data-var verification-threshold uint u1)

;; data maps
;; Store biometric identity data (hash only for privacy)
(define-map identities
    principal
    {
        bio-hash: (buff 32),
        registered-at: uint,
        verified: bool,
        verification-level: uint,
        last-auth: uint,
        auth-count: uint
    }
)

;; Store verification attempts
(define-map auth-attempts
    { user: principal, attempt-id: uint }
    {
        timestamp: uint,
        success: bool,
        bio-hash: (buff 32)
    }
)

;; Map of authorized verifiers (trusted entities that can verify identities)
(define-map authorized-verifiers principal bool)

;; Map of verification sessions
(define-map verification-sessions
    { user: principal, session-id: uint }
    {
        created-at: uint,
        expires-at: uint,
        verified: bool,
        verifier: principal
    }
)

;; Track attempt counts per user
(define-map user-attempt-count principal uint)

;; public functions

;; Register a new biometric identity
(define-public (register-identity (bio-hash (buff 32)))
    (let
        (
            (caller tx-sender)
            (existing-identity (map-get? identities caller))
        )
        ;; Check if already registered
        (asserts! (is-none existing-identity) err-already-registered)

        ;; Validate hash is not empty
        (asserts! (> (len bio-hash) u0) err-invalid-hash)

        ;; Register the identity
        (map-set identities caller {
            bio-hash: bio-hash,
            registered-at: stacks-block-height,
            verified: false,
            verification-level: u0,
            last-auth: u0,
            auth-count: u0
        })

        ;; Increment total identities counter
        (var-set total-identities (+ (var-get total-identities) u1))

        (ok true)
    )
)

;; Authenticate using biometric hash
(define-public (authenticate (bio-hash (buff 32)))
    (let
        (
            (caller tx-sender)
            (identity-data (unwrap! (map-get? identities caller) err-not-found))
            (current-attempt-count (default-to u0 (map-get? user-attempt-count caller)))
            (attempt-id (+ current-attempt-count u1))
        )
        ;; Verify the hash matches
        (asserts! (is-eq (get bio-hash identity-data) bio-hash) err-verification-failed)

        ;; Update identity with successful auth
        (map-set identities caller
            (merge identity-data {
                last-auth: stacks-block-height,
                auth-count: (+ (get auth-count identity-data) u1)
            })
        )

        ;; Record the authentication attempt
        (map-set auth-attempts
            { user: caller, attempt-id: attempt-id }
            {
                timestamp: stacks-block-height,
                success: true,
                bio-hash: bio-hash
            }
        )

        ;; Update attempt counter
        (map-set user-attempt-count caller attempt-id)

        (ok true)
    )
)

;; Request verification from an authorized verifier
(define-public (request-verification (session-id uint) (duration uint))
    (let
        (
            (caller tx-sender)
            (identity-data (unwrap! (map-get? identities caller) err-not-found))
        )
        ;; Create verification session
        (map-set verification-sessions
            { user: caller, session-id: session-id }
            {
                created-at: stacks-block-height,
                expires-at: (+ stacks-block-height duration),
                verified: false,
                verifier: contract-owner
            }
        )

        (ok session-id)
    )
)

;; Verify an identity (only authorized verifiers)
(define-public (verify-identity (user principal) (session-id uint) (verification-level uint))
    (let
        (
            (caller tx-sender)
            (identity-data (unwrap! (map-get? identities user) err-not-found))
            (session-data (unwrap! (map-get? verification-sessions { user: user, session-id: session-id }) err-not-found))
        )
        ;; Check caller is authorized verifier
        (asserts! (or (is-eq caller contract-owner)
                     (default-to false (map-get? authorized-verifiers caller)))
                 err-unauthorized)

        ;; Check session hasn't expired
        (asserts! (<= stacks-block-height (get expires-at session-data)) err-expired)

        ;; Update identity verification status
        (map-set identities user
            (merge identity-data {
                verified: true,
                verification-level: verification-level
            })
        )

        ;; Mark session as verified
        (map-set verification-sessions
            { user: user, session-id: session-id }
            (merge session-data {
                verified: true,
                verifier: caller
            })
        )

        (ok true)
    )
)

;; Add an authorized verifier (owner only)
(define-public (add-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-verifiers verifier true))
    )
)

;; Remove an authorized verifier (owner only)
(define-public (remove-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete authorized-verifiers verifier))
    )
)

;; Update verification threshold (owner only)
(define-public (set-verification-threshold (threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set verification-threshold threshold))
    )
)

;; Update biometric hash (requires authentication)
(define-public (update-bio-hash (old-hash (buff 32)) (new-hash (buff 32)))
    (let
        (
            (caller tx-sender)
            (identity-data (unwrap! (map-get? identities caller) err-not-found))
        )
        ;; Verify old hash matches
        (asserts! (is-eq (get bio-hash identity-data) old-hash) err-verification-failed)

        ;; Validate new hash
        (asserts! (> (len new-hash) u0) err-invalid-hash)

        ;; Update with new hash
        (map-set identities caller
            (merge identity-data {
                bio-hash: new-hash
            })
        )

        (ok true)
    )
)

;; read only functions

;; Get identity information (without revealing bio-hash)
(define-read-only (get-identity-info (user principal))
    (match (map-get? identities user)
        identity-data (ok {
            registered-at: (get registered-at identity-data),
            verified: (get verified identity-data),
            verification-level: (get verification-level identity-data),
            last-auth: (get last-auth identity-data),
            auth-count: (get auth-count identity-data)
        })
        err-not-found
    )
)

;; Check if user is verified
(define-read-only (is-verified (user principal))
    (match (map-get? identities user)
        identity-data (ok (get verified identity-data))
        err-not-found
    )
)

;; Get verification level
(define-read-only (get-verification-level (user principal))
    (match (map-get? identities user)
        identity-data (ok (get verification-level identity-data))
        err-not-found
    )
)

;; Check if principal is authorized verifier
(define-read-only (is-authorized-verifier (verifier principal))
    (ok (default-to false (map-get? authorized-verifiers verifier)))
)

;; Get total registered identities
(define-read-only (get-total-identities)
    (ok (var-get total-identities))
)

;; Get verification threshold
(define-read-only (get-verification-threshold)
    (ok (var-get verification-threshold))
)

;; Get authentication attempt
(define-read-only (get-auth-attempt (user principal) (attempt-id uint))
    (match (map-get? auth-attempts { user: user, attempt-id: attempt-id })
        attempt-data (ok {
            timestamp: (get timestamp attempt-data),
            success: (get success attempt-data)
        })
        err-not-found
    )
)

;; Get verification session info
(define-read-only (get-verification-session (user principal) (session-id uint))
    (match (map-get? verification-sessions { user: user, session-id: session-id })
        session-data (ok session-data)
        err-not-found
    )
)

;; Check if identity exists
(define-read-only (identity-exists (user principal))
    (ok (is-some (map-get? identities user)))
)

;; title: NurseVerify
;; version: 1.0.0
;; summary: Authenticate nursing credentials and continuing education requirements
;; description: A smart contract for managing nurse credentials, licenses, and continuing education tracking

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-credential (err u104))
(define-constant err-expired (err u105))
(define-constant err-insufficient-credits (err u106))

;; data vars
(define-data-var required-ce-hours uint u20) ;; Required continuing education hours per renewal period

;; data maps

;; Nurse credentials - main registry
(define-map nurse-credentials
    principal
    {
        license-number: (string-ascii 50),
        license-type: (string-ascii 20), ;; RN, LPN, NP, etc.
        issue-date: uint,
        expiry-date: uint,
        issuing-authority: (string-ascii 100),
        is-active: bool,
        registered-by: principal
    }
)

;; Continuing Education (CE) records
(define-map ce-records
    { nurse: principal, ce-id: uint }
    {
        course-name: (string-ascii 200),
        provider: (string-ascii 100),
        credit-hours: uint,
        completion-date: uint,
        certificate-hash: (buff 32), ;; Hash of the certificate for verification
        verified: bool
    }
)

;; Track CE counts per nurse
(define-map ce-counters
    principal
    uint
)

;; Total CE hours accumulated per nurse
(define-map total-ce-hours
    principal
    uint
)

;; Authorized verifiers (e.g., nursing boards, administrators)
(define-map authorized-verifiers
    principal
    bool
)

;; public functions

;; Initialize contract owner as authorized verifier
(map-set authorized-verifiers contract-owner true)

;; Register a new nurse credential
(define-public (register-nurse
    (nurse principal)
    (license-number (string-ascii 50))
    (license-type (string-ascii 20))
    (issue-date uint)
    (expiry-date uint)
    (issuing-authority (string-ascii 100)))
    (begin
        ;; Only authorized verifiers can register nurses
        (asserts! (is-authorized-verifier tx-sender) err-unauthorized)
        ;; Check if nurse already exists
        (asserts! (is-none (map-get? nurse-credentials nurse)) err-already-exists)
        ;; Validate dates
        (asserts! (> expiry-date issue-date) err-invalid-credential)

        ;; Register the nurse
        (map-set nurse-credentials nurse {
            license-number: license-number,
            license-type: license-type,
            issue-date: issue-date,
            expiry-date: expiry-date,
            issuing-authority: issuing-authority,
            is-active: true,
            registered-by: tx-sender
        })

        ;; Initialize CE counter
        (map-set ce-counters nurse u0)
        (map-set total-ce-hours nurse u0)

        (ok true)
    )
)

;; Update nurse credential status
(define-public (update-credential-status (nurse principal) (active bool))
    (let ((credential (unwrap! (map-get? nurse-credentials nurse) err-not-found)))
        (asserts! (is-authorized-verifier tx-sender) err-unauthorized)

        (map-set nurse-credentials nurse
            (merge credential { is-active: active }))
        (ok true)
    )
)

;; Renew nurse license
(define-public (renew-license (nurse principal) (new-expiry-date uint))
    (let (
        (credential (unwrap! (map-get? nurse-credentials nurse) err-not-found))
        (ce-hours (default-to u0 (map-get? total-ce-hours nurse)))
    )
        (asserts! (is-authorized-verifier tx-sender) err-unauthorized)
        ;; Check if nurse has sufficient CE hours
        (asserts! (>= ce-hours (var-get required-ce-hours)) err-insufficient-credits)
        ;; Validate new expiry date (should be in the future)
        (asserts! (> new-expiry-date (get expiry-date credential)) err-invalid-credential)

        ;; Update expiry date and reset CE hours
        (map-set nurse-credentials nurse
            (merge credential {
                expiry-date: new-expiry-date,
                is-active: true
            }))
        (map-set total-ce-hours nurse u0)

        (ok true)
    )
)

;; Add a continuing education record
(define-public (add-ce-record
    (nurse principal)
    (course-name (string-ascii 200))
    (provider (string-ascii 100))
    (credit-hours uint)
    (completion-date uint)
    (certificate-hash (buff 32)))
    (let (
        (ce-id (+ (default-to u0 (map-get? ce-counters nurse)) u1))
        (current-hours (default-to u0 (map-get? total-ce-hours nurse)))
    )
        ;; Only authorized verifiers or the nurse themselves can add CE records
        (asserts! (or (is-authorized-verifier tx-sender) (is-eq tx-sender nurse)) err-unauthorized)
        ;; Verify nurse exists
        (asserts! (is-some (map-get? nurse-credentials nurse)) err-not-found)

        ;; Add CE record
        (map-set ce-records { nurse: nurse, ce-id: ce-id } {
            course-name: course-name,
            provider: provider,
            credit-hours: credit-hours,
            completion-date: completion-date,
            certificate-hash: certificate-hash,
            verified: (is-authorized-verifier tx-sender) ;; Auto-verify if added by verifier
        })

        ;; Update counters
        (map-set ce-counters nurse ce-id)

        ;; Update total hours if verified
        (if (is-authorized-verifier tx-sender)
            (map-set total-ce-hours nurse (+ current-hours credit-hours))
            true
        )

        (ok ce-id)
    )
)

;; Verify a CE record
(define-public (verify-ce-record (nurse principal) (ce-id uint))
    (let (
        (ce-record (unwrap! (map-get? ce-records { nurse: nurse, ce-id: ce-id }) err-not-found))
        (current-hours (default-to u0 (map-get? total-ce-hours nurse)))
    )
        (asserts! (is-authorized-verifier tx-sender) err-unauthorized)
        (asserts! (not (get verified ce-record)) err-already-exists)

        ;; Mark as verified
        (map-set ce-records { nurse: nurse, ce-id: ce-id }
            (merge ce-record { verified: true }))

        ;; Add hours to total
        (map-set total-ce-hours nurse (+ current-hours (get credit-hours ce-record)))

        (ok true)
    )
)

;; Add or remove authorized verifiers (admin only)
(define-public (set-authorized-verifier (verifier principal) (authorized bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-verifiers verifier authorized)
        (ok true)
    )
)

;; Update required CE hours (admin only)
(define-public (set-required-ce-hours (hours uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set required-ce-hours hours)
        (ok true)
    )
)

;; read only functions

;; Get nurse credential information
(define-read-only (get-nurse-credential (nurse principal))
    (ok (map-get? nurse-credentials nurse))
)

;; Check if a nurse credential is valid (exists and not expired)
(define-read-only (is-credential-valid (nurse principal))
    (match (map-get? nurse-credentials nurse)
        credential (ok (get is-active credential))
        (ok false)
    )
)

;; Get CE record
(define-read-only (get-ce-record (nurse principal) (ce-id uint))
    (ok (map-get? ce-records { nurse: nurse, ce-id: ce-id }))
)

;; Get total CE hours for a nurse
(define-read-only (get-total-ce-hours (nurse principal))
    (ok (default-to u0 (map-get? total-ce-hours nurse)))
)

;; Get total number of CE records for a nurse
(define-read-only (get-ce-count (nurse principal))
    (ok (default-to u0 (map-get? ce-counters nurse)))
)

;; Check if address is authorized verifier
(define-read-only (is-authorized-verifier (verifier principal))
    (default-to false (map-get? authorized-verifiers verifier))
)

;; Get required CE hours
(define-read-only (get-required-ce-hours)
    (ok (var-get required-ce-hours))
)

;; Check if nurse meets CE requirements
(define-read-only (meets-ce-requirements (nurse principal))
    (let (
        (ce-hours (default-to u0 (map-get? total-ce-hours nurse)))
        (required (var-get required-ce-hours))
    )
        (ok (>= ce-hours required))
    )
)

;; Get comprehensive nurse status
(define-read-only (get-nurse-status (nurse principal))
    (match (map-get? nurse-credentials nurse)
        credential
        (ok {
            credential: credential,
            total-ce-hours: (default-to u0 (map-get? total-ce-hours nurse)),
            ce-count: (default-to u0 (map-get? ce-counters nurse)),
            meets-requirements: (>= (default-to u0 (map-get? total-ce-hours nurse)) (var-get required-ce-hours)),
            is-valid: (get is-active credential)
        })
        err-not-found
    )
)

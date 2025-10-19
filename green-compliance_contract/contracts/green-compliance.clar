;; title: green-compliance
;; version: 1.0.0
;; summary: Smart contract ensuring regulatory compliance for carbon credit transactions across jurisdictions
;; description: This contract manages carbon credit transactions with multi-jurisdiction compliance verification,
;;              regulatory oversight, and comprehensive transaction tracking.

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-JURISDICTION-EXISTS (err u101))
(define-constant ERR-JURISDICTION-NOT-FOUND (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-COMPLIANCE-CHECK-FAILED (err u104))
(define-constant ERR-TRANSACTION-NOT-FOUND (err u105))
(define-constant ERR-ENTITY-NOT-REGISTERED (err u106))
(define-constant ERR-ENTITY-SUSPENDED (err u107))
(define-constant ERR-JURISDICTION-INACTIVE (err u108))
(define-constant ERR-EXCEEDS-LIMIT (err u109))

;; Roles
(define-constant ROLE-ADMIN u1)
(define-constant ROLE-REGULATOR u2)
(define-constant ROLE-AUDITOR u3)

;; data vars
;;

(define-data-var contract-owner principal tx-sender)
(define-data-var transaction-counter uint u0)

;; data maps
;;

;; Jurisdictions registry
(define-map jurisdictions
    { jurisdiction-id: (string-ascii 10) }
    {
        name: (string-ascii 100),
        regulator: principal,
        min-transaction-amount: uint,
        max-transaction-amount: uint,
        active: bool
    }
)

;; Registered entities (buyers/sellers of carbon credits)
(define-map entities
    { entity-address: principal }
    {
        name: (string-ascii 100),
        jurisdiction-id: (string-ascii 10),
        registered-at: uint,
        status: (string-ascii 20),  ;; "active", "suspended", "revoked"
        compliance-score: uint      ;; 0-100
    }
)

;; Transaction records
(define-map transactions
    { transaction-id: uint }
    {
        from: principal,
        to: principal,
        amount: uint,
        jurisdiction-from: (string-ascii 10),
        jurisdiction-to: (string-ascii 10),
        timestamp: uint,
        status: (string-ascii 20),  ;; "pending", "approved", "rejected"
        verified-by: (optional principal)
    }
)

;; Role assignments
(define-map user-roles
    { user: principal }
    { role: uint }
)

;; Compliance rules per jurisdiction pair
(define-map compliance-rules
    { from-jurisdiction: (string-ascii 10), to-jurisdiction: (string-ascii 10) }
    {
        allowed: bool,
        requires-verification: bool,
        min-compliance-score: uint
    }
)

;; public functions
;;

;; Initialize contract owner with admin role
(map-set user-roles { user: tx-sender } { role: ROLE-ADMIN })

;; Admin function: Register a new jurisdiction
(define-public (register-jurisdiction
    (jurisdiction-id (string-ascii 10))
    (name (string-ascii 100))
    (regulator principal)
    (min-amount uint)
    (max-amount uint))
    (begin
        (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? jurisdictions { jurisdiction-id: jurisdiction-id })) ERR-JURISDICTION-EXISTS)
        (ok (map-set jurisdictions
            { jurisdiction-id: jurisdiction-id }
            {
                name: name,
                regulator: regulator,
                min-transaction-amount: min-amount,
                max-transaction-amount: max-amount,
                active: true
            }
        ))
    )
)

;; Admin function: Update jurisdiction status
(define-public (update-jurisdiction-status (jurisdiction-id (string-ascii 10)) (active bool))
    (let ((jurisdiction (unwrap! (map-get? jurisdictions { jurisdiction-id: jurisdiction-id }) ERR-JURISDICTION-NOT-FOUND)))
        (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
        (ok (map-set jurisdictions
            { jurisdiction-id: jurisdiction-id }
            (merge jurisdiction { active: active })
        ))
    )
)

;; Register an entity (buyer/seller of carbon credits)
(define-public (register-entity
    (entity-address principal)
    (name (string-ascii 100))
    (jurisdiction-id (string-ascii 10)))
    (begin
        (asserts! (or (is-admin tx-sender) (is-eq tx-sender entity-address)) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? jurisdictions { jurisdiction-id: jurisdiction-id })) ERR-JURISDICTION-NOT-FOUND)
        (ok (map-set entities
            { entity-address: entity-address }
            {
                name: name,
                jurisdiction-id: jurisdiction-id,
                registered-at: stacks-block-height,
                status: "active",
                compliance-score: u50  ;; Default starting score
            }
        ))
    )
)

;; Regulator function: Update entity compliance score
(define-public (update-compliance-score (entity-address principal) (score uint))
    (let ((entity (unwrap! (map-get? entities { entity-address: entity-address }) ERR-ENTITY-NOT-REGISTERED)))
        (asserts! (or (is-admin tx-sender) (is-regulator tx-sender)) ERR-NOT-AUTHORIZED)
        (asserts! (<= score u100) ERR-INVALID-AMOUNT)
        (ok (map-set entities
            { entity-address: entity-address }
            (merge entity { compliance-score: score })
        ))
    )
)

;; Regulator function: Suspend/activate entity
(define-public (update-entity-status (entity-address principal) (status (string-ascii 20)))
    (let ((entity (unwrap! (map-get? entities { entity-address: entity-address }) ERR-ENTITY-NOT-REGISTERED)))
        (asserts! (or (is-admin tx-sender) (is-regulator tx-sender)) ERR-NOT-AUTHORIZED)
        (ok (map-set entities
            { entity-address: entity-address }
            (merge entity { status: status })
        ))
    )
)

;; Admin function: Set compliance rules between jurisdictions
(define-public (set-compliance-rule
    (from-jurisdiction (string-ascii 10))
    (to-jurisdiction (string-ascii 10))
    (allowed bool)
    (requires-verification bool)
    (min-compliance-score uint))
    (begin
        (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? jurisdictions { jurisdiction-id: from-jurisdiction })) ERR-JURISDICTION-NOT-FOUND)
        (asserts! (is-some (map-get? jurisdictions { jurisdiction-id: to-jurisdiction })) ERR-JURISDICTION-NOT-FOUND)
        (ok (map-set compliance-rules
            { from-jurisdiction: from-jurisdiction, to-jurisdiction: to-jurisdiction }
            {
                allowed: allowed,
                requires-verification: requires-verification,
                min-compliance-score: min-compliance-score
            }
        ))
    )
)

;; Submit a carbon credit transaction
(define-public (submit-transaction (to principal) (amount uint))
    (let
        (
            (from-entity (unwrap! (map-get? entities { entity-address: tx-sender }) ERR-ENTITY-NOT-REGISTERED))
            (to-entity (unwrap! (map-get? entities { entity-address: to }) ERR-ENTITY-NOT-REGISTERED))
            (from-jurisdiction-id (get jurisdiction-id from-entity))
            (to-jurisdiction-id (get jurisdiction-id to-entity))
            (from-jurisdiction (unwrap! (map-get? jurisdictions { jurisdiction-id: from-jurisdiction-id }) ERR-JURISDICTION-NOT-FOUND))
            (to-jurisdiction (unwrap! (map-get? jurisdictions { jurisdiction-id: to-jurisdiction-id }) ERR-JURISDICTION-NOT-FOUND))
            (tx-id (+ (var-get transaction-counter) u1))
        )
        ;; Validation checks
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (is-eq (get status from-entity) "active") ERR-ENTITY-SUSPENDED)
        (asserts! (is-eq (get status to-entity) "active") ERR-ENTITY-SUSPENDED)
        (asserts! (get active from-jurisdiction) ERR-JURISDICTION-INACTIVE)
        (asserts! (get active to-jurisdiction) ERR-JURISDICTION-INACTIVE)
        (asserts! (>= amount (get min-transaction-amount from-jurisdiction)) ERR-INVALID-AMOUNT)
        (asserts! (<= amount (get max-transaction-amount from-jurisdiction)) ERR-EXCEEDS-LIMIT)

        ;; Check compliance
        (asserts! (check-compliance from-entity to-entity from-jurisdiction-id to-jurisdiction-id) ERR-COMPLIANCE-CHECK-FAILED)

        ;; Record transaction
        (map-set transactions
            { transaction-id: tx-id }
            {
                from: tx-sender,
                to: to,
                amount: amount,
                jurisdiction-from: from-jurisdiction-id,
                jurisdiction-to: to-jurisdiction-id,
                timestamp: stacks-block-height,
                status: "pending",
                verified-by: none
            }
        )
        (var-set transaction-counter tx-id)
        (ok tx-id)
    )
)

;; Regulator function: Verify/approve transaction
(define-public (verify-transaction (transaction-id uint) (approved bool))
    (let
        (
            (transaction (unwrap! (map-get? transactions { transaction-id: transaction-id }) ERR-TRANSACTION-NOT-FOUND))
        )
        (asserts! (or (is-admin tx-sender) (is-regulator tx-sender)) ERR-NOT-AUTHORIZED)
        (ok (map-set transactions
            { transaction-id: transaction-id }
            (merge transaction {
                status: (if approved "approved" "rejected"),
                verified-by: (some tx-sender)
            })
        ))
    )
)

;; Admin function: Assign role to user
(define-public (assign-role (user principal) (role uint))
    (begin
        (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)
        (ok (map-set user-roles { user: user } { role: role }))
    )
)

;; read only functions
;;

;; Check if user is admin
(define-read-only (is-admin (user principal))
    (match (map-get? user-roles { user: user })
        role-data (is-eq (get role role-data) ROLE-ADMIN)
        false
    )
)

;; Check if user is regulator
(define-read-only (is-regulator (user principal))
    (match (map-get? user-roles { user: user })
        role-data (is-eq (get role role-data) ROLE-REGULATOR)
        false
    )
)

;; Check if user is auditor
(define-read-only (is-auditor (user principal))
    (match (map-get? user-roles { user: user })
        role-data (is-eq (get role role-data) ROLE-AUDITOR)
        false
    )
)

;; Get jurisdiction details
(define-read-only (get-jurisdiction (jurisdiction-id (string-ascii 10)))
    (map-get? jurisdictions { jurisdiction-id: jurisdiction-id })
)

;; Get entity details
(define-read-only (get-entity (entity-address principal))
    (map-get? entities { entity-address: entity-address })
)

;; Get transaction details
(define-read-only (get-transaction (transaction-id uint))
    (map-get? transactions { transaction-id: transaction-id })
)

;; Get compliance rule
(define-read-only (get-compliance-rule (from-jurisdiction (string-ascii 10)) (to-jurisdiction (string-ascii 10)))
    (map-get? compliance-rules { from-jurisdiction: from-jurisdiction, to-jurisdiction: to-jurisdiction })
)

;; Get current transaction counter
(define-read-only (get-transaction-count)
    (ok (var-get transaction-counter))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok (var-get contract-owner))
)

;; private functions
;;

;; Check compliance between two entities
(define-private (check-compliance
    (from-entity { name: (string-ascii 100), jurisdiction-id: (string-ascii 10), registered-at: uint, status: (string-ascii 20), compliance-score: uint })
    (to-entity { name: (string-ascii 100), jurisdiction-id: (string-ascii 10), registered-at: uint, status: (string-ascii 20), compliance-score: uint })
    (from-jurisdiction-id (string-ascii 10))
    (to-jurisdiction-id (string-ascii 10)))
    (let
        (
            (rule (map-get? compliance-rules { from-jurisdiction: from-jurisdiction-id, to-jurisdiction: to-jurisdiction-id }))
        )
        (match rule
            compliance-data
                (and
                    (get allowed compliance-data)
                    (>= (get compliance-score from-entity) (get min-compliance-score compliance-data))
                    (>= (get compliance-score to-entity) (get min-compliance-score compliance-data))
                )
            true  ;; No specific rule means transaction is allowed by default
        )
    )
)

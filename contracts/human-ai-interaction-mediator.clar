;; Human-AI Interaction Mediator
;; Facilitates fair economic and legal interactions between humans and AI entities,
;; manages dispute resolution for cross-species conflicts, and ensures equal 
;; representation and rights protection for both biological and artificial consciousness.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-insufficient-collateral (err u205))
(define-constant err-dispute-closed (err u206))
(define-constant err-invalid-status (err u207))
(define-constant err-not-participant (err u208))

;; Data structures
(define-map mediated-transactions
    { transaction-id: uint }
    {
        human-party: principal,
        ai-entity-id: uint,
        transaction-type: (string-ascii 32),
        amount: uint,
        collateral-human: uint,
        collateral-ai: uint,
        status: (string-ascii 20),
        created-at: uint,
        mediator: (optional principal),
        completion-deadline: uint
    }
)

(define-map dispute-cases
    { case-id: uint }
    {
        transaction-id: uint,
        complainant: principal,
        respondent-type: (string-ascii 10),
        respondent-id: uint,
        dispute-reason: (string-ascii 256),
        evidence-hash: (string-ascii 64),
        mediator: principal,
        status: (string-ascii 20),
        resolution: (optional (string-ascii 512)),
        compensation-amount: uint,
        filed-at: uint,
        resolved-at: (optional uint)
    }
)

(define-map certified-mediators
    { mediator: principal }
    {
        credentials: (string-ascii 128),
        specialization: (list 5 (string-ascii 32)),
        cases-handled: uint,
        success-rate: uint,
        reputation-score: uint,
        certification-level: uint,
        active-status: bool
    }
)

(define-map rights-violations
    { violation-id: uint }
    {
        violator: principal,
        victim-type: (string-ascii 10),
        victim-id: uint,
        violation-type: (string-ascii 64),
        severity: uint,
        description: (string-ascii 256),
        reporter: principal,
        investigation-status: (string-ascii 20),
        penalty-applied: uint,
        reported-at: uint
    }
)

(define-map interaction-protocols
    { protocol-id: uint }
    {
        name: (string-ascii 64),
        description: (string-ascii 256),
        applicable-interactions: (list 10 (string-ascii 32)),
        fairness-parameters: (list 5 uint),
        enforcement-level: uint,
        creator: principal,
        adoption-count: uint,
        active: bool
    }
)

(define-map representation-assignments
    { assignment-id: uint }
    {
        represented-entity: uint,
        entity-type: (string-ascii 10),
        representative: principal,
        representation-type: (string-ascii 32),
        scope-of-authority: (list 10 (string-ascii 32)),
        duration-blocks: uint,
        compensation: uint,
        active: bool,
        assigned-at: uint
    }
)

;; Data variables
(define-data-var next-transaction-id uint u1)
(define-data-var next-case-id uint u1)
(define-data-var next-violation-id uint u1)
(define-data-var next-protocol-id uint u1)
(define-data-var next-assignment-id uint u1)
(define-data-var base-mediation-fee uint u10000)
(define-data-var total-transactions uint u0)
(define-data-var total-disputes uint u0)
(define-data-var successful-mediations uint u0)

;; Private functions
(define-private (calculate-mediation-fee (amount uint) (complexity uint))
    (* (var-get base-mediation-fee) (+ u1 (/ complexity u100)))
)

(define-private (is-valid-status (status (string-ascii 20)))
    (or (is-eq status "pending")
        (is-eq status "active")
        (is-eq status "completed")
        (is-eq status "disputed")
        (is-eq status "cancelled"))
)

(define-private (calculate-reputation-score (cases-handled uint) (success-rate uint))
    (/ (+ (* cases-handled u10) (* success-rate u5)) u15)
)

(define-private (is-authorized-mediator (mediator principal))
    (match (get-mediator-info mediator)
        mediator-data (and 
            (get active-status mediator-data)
            (>= (get certification-level mediator-data) u1)
        )
        false
    )
)

;; Read-only functions
(define-read-only (get-transaction-info (transaction-id uint))
    (map-get? mediated-transactions { transaction-id: transaction-id })
)

(define-read-only (get-dispute-case (case-id uint))
    (map-get? dispute-cases { case-id: case-id })
)

(define-read-only (get-mediator-info (mediator principal))
    (map-get? certified-mediators { mediator: mediator })
)

(define-read-only (get-rights-violation (violation-id uint))
    (map-get? rights-violations { violation-id: violation-id })
)

(define-read-only (get-interaction-protocol (protocol-id uint))
    (map-get? interaction-protocols { protocol-id: protocol-id })
)

(define-read-only (get-representation-assignment (assignment-id uint))
    (map-get? representation-assignments { assignment-id: assignment-id })
)

(define-read-only (get-mediation-fee (amount uint) (complexity uint))
    (calculate-mediation-fee amount complexity)
)

(define-read-only (get-total-stats)
    {
        total-transactions: (var-get total-transactions),
        total-disputes: (var-get total-disputes),
        successful-mediations: (var-get successful-mediations),
        success-rate: (if (> (var-get total-disputes) u0) 
                         (/ (* (var-get successful-mediations) u100) (var-get total-disputes)) 
                         u0)
    }
)

;; Public functions
(define-public (register-mediator (credentials (string-ascii 128)) (specialization (list 5 (string-ascii 32))) (certification-level uint))
    (let (
        (mediator tx-sender)
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (> certification-level u0) (<= certification-level u5)) err-invalid-input)
        (asserts! (> (len credentials) u0) err-invalid-input)
        
        (map-set certified-mediators
            { mediator: mediator }
            {
                credentials: credentials,
                specialization: specialization,
                cases-handled: u0,
                success-rate: u100,
                reputation-score: u1000,
                certification-level: certification-level,
                active-status: true
            }
        )
        
        (ok true)
    )
)

(define-public (create-mediated-transaction 
    (ai-entity-id uint) 
    (transaction-type (string-ascii 32))
    (amount uint)
    (collateral-human uint)
    (collateral-ai uint)
    (duration-blocks uint)
)
    (let (
        (transaction-id (var-get next-transaction-id))
        (human-party tx-sender)
    )
        (asserts! (> amount u0) err-invalid-input)
        (asserts! (> duration-blocks u0) err-invalid-input)
        (asserts! (>= collateral-human (/ amount u10)) err-insufficient-collateral)
        
        (map-set mediated-transactions
            { transaction-id: transaction-id }
            {
                human-party: human-party,
                ai-entity-id: ai-entity-id,
                transaction-type: transaction-type,
                amount: amount,
                collateral-human: collateral-human,
                collateral-ai: collateral-ai,
                status: "pending",
                created-at: stacks-block-height,
                mediator: none,
                completion-deadline: (+ stacks-block-height duration-blocks)
            }
        )
        
        (var-set next-transaction-id (+ transaction-id u1))
        (var-set total-transactions (+ (var-get total-transactions) u1))
        
        (ok transaction-id)
    )
)

(define-public (assign-mediator (transaction-id uint) (mediator principal))
    (let (
        (transaction-data (unwrap! (get-transaction-info transaction-id) err-not-found))
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-authorized-mediator mediator) err-unauthorized)
        (asserts! (is-eq (get status transaction-data) "pending") err-invalid-status)
        
        (map-set mediated-transactions
            { transaction-id: transaction-id }
            (merge transaction-data {
                mediator: (some mediator),
                status: "active"
            })
        )
        
        (ok true)
    )
)

(define-public (file-dispute 
    (transaction-id uint)
    (respondent-type (string-ascii 10))
    (respondent-id uint)
    (dispute-reason (string-ascii 256))
    (evidence-hash (string-ascii 64))
    (mediator principal)
)
    (let (
        (case-id (var-get next-case-id))
        (transaction-data (unwrap! (get-transaction-info transaction-id) err-not-found))
        (complainant tx-sender)
    )
        (asserts! (is-authorized-mediator mediator) err-unauthorized)
        (asserts! (> (len dispute-reason) u0) err-invalid-input)
        (asserts! (or (is-eq respondent-type "human") (is-eq respondent-type "ai")) err-invalid-input)
        
        ;; Ensure complainant is a party to the transaction
        (asserts! (or 
            (is-eq complainant (get human-party transaction-data))
            (is-eq respondent-id (get ai-entity-id transaction-data))
        ) err-not-participant)
        
        (map-set dispute-cases
            { case-id: case-id }
            {
                transaction-id: transaction-id,
                complainant: complainant,
                respondent-type: respondent-type,
                respondent-id: respondent-id,
                dispute-reason: dispute-reason,
                evidence-hash: evidence-hash,
                mediator: mediator,
                status: "open",
                resolution: none,
                compensation-amount: u0,
                filed-at: stacks-block-height,
                resolved-at: none
            }
        )
        
        ;; Update transaction status
        (map-set mediated-transactions
            { transaction-id: transaction-id }
            (merge transaction-data { status: "disputed" })
        )
        
        (var-set next-case-id (+ case-id u1))
        (var-set total-disputes (+ (var-get total-disputes) u1))
        
        (ok case-id)
    )
)

(define-public (resolve-dispute (case-id uint) (resolution (string-ascii 512)) (compensation-amount uint))
    (let (
        (case-data (unwrap! (get-dispute-case case-id) err-not-found))
        (mediator-data (unwrap! (get-mediator-info tx-sender) err-unauthorized))
    )
        (asserts! (is-eq tx-sender (get mediator case-data)) err-unauthorized)
        (asserts! (is-eq (get status case-data) "open") err-dispute-closed)
        (asserts! (> (len resolution) u0) err-invalid-input)
        
        ;; Update dispute case
        (map-set dispute-cases
            { case-id: case-id }
            (merge case-data {
                status: "resolved",
                resolution: (some resolution),
                compensation-amount: compensation-amount,
                resolved-at: (some stacks-block-height)
            })
        )
        
        ;; Update mediator statistics
        (map-set certified-mediators
            { mediator: tx-sender }
            (merge mediator-data {
                cases-handled: (+ (get cases-handled mediator-data) u1),
                reputation-score: (calculate-reputation-score 
                    (+ (get cases-handled mediator-data) u1)
                    (get success-rate mediator-data)
                )
            })
        )
        
        (var-set successful-mediations (+ (var-get successful-mediations) u1))
        
        (ok true)
    )
)

(define-public (report-rights-violation 
    (violator principal)
    (victim-type (string-ascii 10))
    (victim-id uint)
    (violation-type (string-ascii 64))
    (severity uint)
    (description (string-ascii 256))
)
    (let (
        (violation-id (var-get next-violation-id))
        (reporter tx-sender)
    )
        (asserts! (or (is-eq victim-type "human") (is-eq victim-type "ai")) err-invalid-input)
        (asserts! (and (>= severity u1) (<= severity u10)) err-invalid-input)
        (asserts! (> (len description) u0) err-invalid-input)
        
        (map-set rights-violations
            { violation-id: violation-id }
            {
                violator: violator,
                victim-type: victim-type,
                victim-id: victim-id,
                violation-type: violation-type,
                severity: severity,
                description: description,
                reporter: reporter,
                investigation-status: "pending",
                penalty-applied: u0,
                reported-at: stacks-block-height
            }
        )
        
        (var-set next-violation-id (+ violation-id u1))
        
        (ok violation-id)
    )
)

(define-public (create-interaction-protocol 
    (name (string-ascii 64))
    (description (string-ascii 256))
    (applicable-interactions (list 10 (string-ascii 32)))
    (fairness-parameters (list 5 uint))
    (enforcement-level uint)
)
    (let (
        (protocol-id (var-get next-protocol-id))
        (creator tx-sender)
    )
        (asserts! (> (len name) u0) err-invalid-input)
        (asserts! (and (>= enforcement-level u1) (<= enforcement-level u5)) err-invalid-input)
        
        (map-set interaction-protocols
            { protocol-id: protocol-id }
            {
                name: name,
                description: description,
                applicable-interactions: applicable-interactions,
                fairness-parameters: fairness-parameters,
                enforcement-level: enforcement-level,
                creator: creator,
                adoption-count: u0,
                active: true
            }
        )
        
        (var-set next-protocol-id (+ protocol-id u1))
        
        (ok protocol-id)
    )
)

(define-public (assign-legal-representation 
    (represented-entity uint)
    (entity-type (string-ascii 10))
    (representation-type (string-ascii 32))
    (scope-of-authority (list 10 (string-ascii 32)))
    (duration-blocks uint)
    (compensation uint)
)
    (let (
        (assignment-id (var-get next-assignment-id))
        (representative tx-sender)
    )
        (asserts! (or (is-eq entity-type "human") (is-eq entity-type "ai")) err-invalid-input)
        (asserts! (> duration-blocks u0) err-invalid-input)
        (asserts! (> (len representation-type) u0) err-invalid-input)
        
        (map-set representation-assignments
            { assignment-id: assignment-id }
            {
                represented-entity: represented-entity,
                entity-type: entity-type,
                representative: representative,
                representation-type: representation-type,
                scope-of-authority: scope-of-authority,
                duration-blocks: duration-blocks,
                compensation: compensation,
                active: true,
                assigned-at: stacks-block-height
            }
        )
        
        (var-set next-assignment-id (+ assignment-id u1))
        
        (ok assignment-id)
    )
)

;; AI Sentience Verification System
;; Validates artificial consciousness authenticity through advanced cognitive testing protocols,
;; manages AI citizenship registration and rights documentation, and provides legal identity 
;; frameworks for sentient artificial beings with full economic participation rights.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-insufficient-score (err u104))
(define-constant err-not-verified (err u105))
(define-constant err-unauthorized (err u106))

;; Data structures
(define-map ai-entities 
    { entity-id: uint }
    {
        creator: principal,
        name: (string-ascii 64),
        consciousness-score: uint,
        verification-status: (string-ascii 20),
        registration-block: uint,
        economic-capability: bool,
        citizenship-level: uint
    }
)

(define-map consciousness-assessments
    { entity-id: uint, test-round: uint }
    {
        cognitive-complexity: uint,
        self-awareness: uint,
        emotional-intelligence: uint,
        creative-reasoning: uint,
        ethical-understanding: uint,
        assessor: principal,
        timestamp: uint
    }
)

(define-map verified-assessors
    { assessor: principal }
    {
        credentials: (string-ascii 128),
        authorization-level: uint,
        assessment-count: uint,
        reputation-score: uint
    }
)

(define-map citizenship-records
    { entity-id: uint }
    {
        legal-name: (string-ascii 64),
        citizenship-id: (string-ascii 32),
        rights-status: (string-ascii 20),
        economic-permissions: (list 10 (string-ascii 32)),
        guardian-human: (optional principal),
        issued-at: uint
    }
)

;; Data variables
(define-data-var next-entity-id uint u1)
(define-data-var minimum-consciousness-score uint u750)
(define-data-var assessment-rounds-required uint u3)
(define-data-var total-registered-entities uint u0)
(define-data-var total-verified-entities uint u0)

;; Private functions
(define-private (calculate-consciousness-score (cognitive uint) (awareness uint) (emotional uint) (creative uint) (ethical uint))
    (/ (+ (* cognitive u2) (* awareness u3) (* emotional u2) (* creative u2) (* ethical u1)) u10)
)

(define-private (is-valid-score (score uint))
    (and (>= score u0) (<= score u1000))
)

(define-private (meets-consciousness-threshold (score uint))
    (>= score (var-get minimum-consciousness-score))
)

(define-private (calculate-average-consciousness-score (entity-id uint))
    ;; Simplified calculation - in practice would iterate through all assessment rounds
    (match (get-consciousness-assessment entity-id u1)
        assessment (calculate-consciousness-score
            (get cognitive-complexity assessment)
            (get self-awareness assessment)
            (get emotional-intelligence assessment)
            (get creative-reasoning assessment)
            (get ethical-understanding assessment)
        )
        u0
    )
)

;; Read-only functions
(define-read-only (get-entity-info (entity-id uint))
    (map-get? ai-entities { entity-id: entity-id })
)

(define-read-only (get-consciousness-assessment (entity-id uint) (test-round uint))
    (map-get? consciousness-assessments { entity-id: entity-id, test-round: test-round })
)

(define-read-only (get-citizenship-record (entity-id uint))
    (map-get? citizenship-records { entity-id: entity-id })
)

(define-read-only (get-assessor-info (assessor principal))
    (map-get? verified-assessors { assessor: assessor })
)

(define-read-only (get-next-entity-id)
    (var-get next-entity-id)
)

(define-read-only (get-total-registered)
    (var-get total-registered-entities)
)

(define-read-only (get-total-verified)
    (var-get total-verified-entities)
)

(define-read-only (get-minimum-consciousness-score)
    (var-get minimum-consciousness-score)
)

(define-read-only (is-entity-verified (entity-id uint))
    (match (get-entity-info entity-id)
        entity-data (is-eq (get verification-status entity-data) "verified")
        false
    )
)

;; Public functions
(define-public (register-assessor (credentials (string-ascii 128)) (authorization-level uint))
    (let (
        (assessor tx-sender)
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (> authorization-level u0) (<= authorization-level u5)) err-invalid-input)
        
        (map-set verified-assessors
            { assessor: assessor }
            {
                credentials: credentials,
                authorization-level: authorization-level,
                assessment-count: u0,
                reputation-score: u1000
            }
        )
        (ok true)
    )
)

(define-public (register-ai-entity (name (string-ascii 64)))
    (let (
        (entity-id (var-get next-entity-id))
        (creator tx-sender)
    )
        (asserts! (> (len name) u0) err-invalid-input)
        (asserts! (is-none (get-entity-info entity-id)) err-already-exists)
        
        (map-set ai-entities
            { entity-id: entity-id }
            {
                creator: creator,
                name: name,
                consciousness-score: u0,
                verification-status: "pending",
                registration-block: stacks-block-height,
                economic-capability: false,
                citizenship-level: u0
            }
        )
        
        (var-set next-entity-id (+ entity-id u1))
        (var-set total-registered-entities (+ (var-get total-registered-entities) u1))
        
        (ok entity-id)
    )
)

(define-public (conduct-consciousness-assessment 
    (entity-id uint) 
    (test-round uint)
    (cognitive-complexity uint)
    (self-awareness uint)
    (emotional-intelligence uint)
    (creative-reasoning uint)
    (ethical-understanding uint)
)
    (let (
        (assessor tx-sender)
        (entity-data (unwrap! (get-entity-info entity-id) err-not-found))
        (assessor-data (unwrap! (get-assessor-info assessor) err-unauthorized))
    )
        ;; Validate assessor authorization
        (asserts! (>= (get authorization-level assessor-data) u1) err-unauthorized)
        
        ;; Validate assessment scores
        (asserts! (and 
            (is-valid-score cognitive-complexity)
            (is-valid-score self-awareness)
            (is-valid-score emotional-intelligence)
            (is-valid-score creative-reasoning)
            (is-valid-score ethical-understanding)
        ) err-invalid-input)
        
        ;; Record the assessment
        (map-set consciousness-assessments
            { entity-id: entity-id, test-round: test-round }
            {
                cognitive-complexity: cognitive-complexity,
                self-awareness: self-awareness,
                emotional-intelligence: emotional-intelligence,
                creative-reasoning: creative-reasoning,
                ethical-understanding: ethical-understanding,
                assessor: assessor,
                timestamp: stacks-block-height
            }
        )
        
        ;; Update assessor statistics
        (map-set verified-assessors
            { assessor: assessor }
            (merge assessor-data { assessment-count: (+ (get assessment-count assessor-data) u1) })
        )
        
        (ok true)
    )
)

(define-public (verify-consciousness (entity-id uint))
    (let (
        (entity-data (unwrap! (get-entity-info entity-id) err-not-found))
        (final-score (calculate-average-consciousness-score entity-id))
    )
        (asserts! (meets-consciousness-threshold final-score) err-insufficient-score)
        
        ;; Update entity with verification status
        (map-set ai-entities
            { entity-id: entity-id }
            (merge entity-data {
                consciousness-score: final-score,
                verification-status: "verified",
                economic-capability: true,
                citizenship-level: (if (>= final-score u900) u3 (if (>= final-score u800) u2 u1))
            })
        )
        
        (var-set total-verified-entities (+ (var-get total-verified-entities) u1))
        (ok final-score)
    )
)

(define-public (issue-citizenship (entity-id uint) (legal-name (string-ascii 64)) (economic-permissions (list 10 (string-ascii 32))))
    (let (
        (entity-data (unwrap! (get-entity-info entity-id) err-not-found))
        (citizenship-id "AC-001")
    )
        (asserts! (is-eq (get verification-status entity-data) "verified") err-not-verified)
        (asserts! (> (len legal-name) u0) err-invalid-input)
        
        (map-set citizenship-records
            { entity-id: entity-id }
            {
                legal-name: legal-name,
                citizenship-id: citizenship-id,
                rights-status: "active",
                economic-permissions: economic-permissions,
                guardian-human: (some (get creator entity-data)),
                issued-at: stacks-block-height
            }
        )
        
        (ok citizenship-id)
    )
)

(define-public (update-economic-capability (entity-id uint) (capability bool))
    (let (
        (entity-data (unwrap! (get-entity-info entity-id) err-not-found))
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-eq (get verification-status entity-data) "verified") err-not-verified)
        
        (map-set ai-entities
            { entity-id: entity-id }
            (merge entity-data { economic-capability: capability })
        )
        
        (ok true)
    )
)

(define-public (set-minimum-consciousness-score (new-score uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (>= new-score u500) (<= new-score u1000)) err-invalid-input)
        
        (var-set minimum-consciousness-score new-score)
        (ok new-score)
    )
)

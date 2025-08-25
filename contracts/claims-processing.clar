;; Claims Processing Contract
;; Handles claim submission, validation, and automated processing

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-CLAIM-NOT-FOUND (err u501))
(define-constant ERR-INVALID-INPUT (err u502))
(define-constant ERR-INSUFFICIENT-COVERAGE (err u503))
(define-constant ERR-CLAIM-ALREADY-PROCESSED (err u504))

;; Data Variables
(define-data-var next-claim-id uint u1)
(define-data-var processing-fee-rate uint u50) ;; 0.5%

;; Data Maps
(define-map claims
  { claim-id: uint }
  {
    policy-id: uint,
    claimant: principal,
    event-id: uint,
    claim-type: (string-ascii 50),
    claim-amount: uint,
    description: (string-ascii 500),
    evidence-hash: (buff 32),
    status: (string-ascii 20),
    filed-at: uint,
    processed-at: uint,
    settlement-amount: uint
  }
)

(define-map damage-assessments
  { claim-id: uint }
  {
    assessor: principal,
    property-damage: uint,
    medical-costs: uint,
    liability-costs: uint,
    total-assessment: uint,
    assessment-notes: (string-ascii 500),
    assessed-at: uint
  }
)

(define-map claim-evidence
  { claim-id: uint, evidence-type: (string-ascii 50) }
  {
    evidence-hash: (buff 32),
    description: (string-ascii 200),
    submitted-by: principal,
    submitted-at: uint,
    verified: bool
  }
)

(define-map settlements
  { claim-id: uint }
  {
    approved-amount: uint,
    processing-fee: uint,
    net-settlement: uint,
    approved-by: principal,
    approved-at: uint,
    payment-status: (string-ascii 20)
  }
)

(define-map claim-validators
  { validator: principal }
  {
    verified: bool,
    claims-processed: uint,
    accuracy-score: uint,
    created-at: uint
  }
)

;; Public Functions

;; Register claim validator
(define-public (register-validator)
  (let ((validator tx-sender))
    (asserts! (is-none (map-get? claim-validators { validator: validator })) ERR-CLAIM-NOT-FOUND)
    (map-set claim-validators
      { validator: validator }
      {
        verified: false,
        claims-processed: u0,
        accuracy-score: u75,
        created-at: block-height
      }
    )
    (ok true)
  )
)

;; Verify validator (admin only)
(define-public (verify-validator (validator principal))
  (let ((validator-data (unwrap! (map-get? claim-validators { validator: validator }) ERR-CLAIM-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set claim-validators
      { validator: validator }
      (merge validator-data { verified: true })
    )
    (ok true)
  )
)

;; Submit claim
(define-public (submit-claim
  (policy-id uint)
  (event-id uint)
  (claim-type (string-ascii 50))
  (claim-amount uint)
  (description (string-ascii 500))
  (evidence-hash (buff 32))
)
  (let ((claim-id (var-get next-claim-id)))
    (asserts! (> claim-amount u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)

    (map-set claims
      { claim-id: claim-id }
      {
        policy-id: policy-id,
        claimant: tx-sender,
        event-id: event-id,
        claim-type: claim-type,
        claim-amount: claim-amount,
        description: description,
        evidence-hash: evidence-hash,
        status: "submitted",
        filed-at: block-height,
        processed-at: u0,
        settlement-amount: u0
      }
    )

    (var-set next-claim-id (+ claim-id u1))
    (ok claim-id)
  )
)

;; Add evidence to claim
(define-public (add-evidence
  (claim-id uint)
  (evidence-type (string-ascii 50))
  (evidence-hash (buff 32))
  (description (string-ascii 200))
)
  (let ((claim-data (unwrap! (map-get? claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get claimant claim-data)) ERR-NOT-AUTHORIZED)

    (map-set claim-evidence
      { claim-id: claim-id, evidence-type: evidence-type }
      {
        evidence-hash: evidence-hash,
        description: description,
        submitted-by: tx-sender,
        submitted-at: block-height,
        verified: false
      }
    )
    (ok true)
  )
)

;; Assess damage
(define-public (assess-damage
  (claim-id uint)
  (property-damage uint)
  (medical-costs uint)
  (liability-costs uint)
  (assessment-notes (string-ascii 500))
)
  (let (
    (claim-data (unwrap! (map-get? claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND))
    (validator-data (unwrap! (map-get? claim-validators { validator: tx-sender }) ERR-NOT-AUTHORIZED))
    (total-assessment (+ property-damage medical-costs liability-costs))
  )
    (asserts! (get verified validator-data) ERR-NOT-AUTHORIZED)

    (map-set damage-assessments
      { claim-id: claim-id }
      {
        assessor: tx-sender,
        property-damage: property-damage,
        medical-costs: medical-costs,
        liability-costs: liability-costs,
        total-assessment: total-assessment,
        assessment-notes: assessment-notes,
        assessed-at: block-height
      }
    )

    (map-set claims
      { claim-id: claim-id }
      (merge claim-data { status: "assessed" })
    )

    (ok total-assessment)
  )
)

;; Process claim automatically
(define-public (process-claim (claim-id uint))
  (let (
    (claim-data (unwrap! (map-get? claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND))
    (assessment-data (unwrap! (map-get? damage-assessments { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND))
    (validator-data (unwrap! (map-get? claim-validators { validator: tx-sender }) ERR-NOT-AUTHORIZED))
    (assessed-amount (get total-assessment assessment-data))
    (claim-amount (get claim-amount claim-data))
    (approved-amount (if (<= assessed-amount claim-amount) assessed-amount claim-amount))
    (processing-fee (/ (* approved-amount (var-get processing-fee-rate)) u10000))
    (net-settlement (- approved-amount processing-fee))
  )
    (asserts! (get verified validator-data) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status claim-data) "assessed") ERR-CLAIM-ALREADY-PROCESSED)

    (map-set settlements
      { claim-id: claim-id }
      {
        approved-amount: approved-amount,
        processing-fee: processing-fee,
        net-settlement: net-settlement,
        approved-by: tx-sender,
        approved-at: block-height,
        payment-status: "approved"
      }
    )

    (map-set claims
      { claim-id: claim-id }
      (merge claim-data {
        status: "approved",
        processed-at: block-height,
        settlement-amount: net-settlement
      })
    )

    (map-set claim-validators
      { validator: tx-sender }
      (merge validator-data { claims-processed: (+ (get claims-processed validator-data) u1) })
    )

    (ok net-settlement)
  )
)

;; Update claim status
(define-public (update-claim-status (claim-id uint) (new-status (string-ascii 20)))
  (let ((claim-data (unwrap! (map-get? claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get claimant claim-data)) ERR-NOT-AUTHORIZED)
    (map-set claims
      { claim-id: claim-id }
      (merge claim-data { status: new-status })
    )
    (ok true)
  )
)

;; Verify evidence
(define-public (verify-evidence (claim-id uint) (evidence-type (string-ascii 50)))
  (let (
    (evidence-data (unwrap! (map-get? claim-evidence { claim-id: claim-id, evidence-type: evidence-type }) ERR-CLAIM-NOT-FOUND))
    (validator-data (unwrap! (map-get? claim-validators { validator: tx-sender }) ERR-NOT-AUTHORIZED))
  )
    (asserts! (get verified validator-data) ERR-NOT-AUTHORIZED)

    (map-set claim-evidence
      { claim-id: claim-id, evidence-type: evidence-type }
      (merge evidence-data { verified: true })
    )
    (ok true)
  )
)

;; Read-only functions

(define-read-only (get-claim (claim-id uint))
  (map-get? claims { claim-id: claim-id })
)

(define-read-only (get-damage-assessment (claim-id uint))
  (map-get? damage-assessments { claim-id: claim-id })
)

(define-read-only (get-claim-evidence (claim-id uint) (evidence-type (string-ascii 50)))
  (map-get? claim-evidence { claim-id: claim-id, evidence-type: evidence-type })
)

(define-read-only (get-settlement (claim-id uint))
  (map-get? settlements { claim-id: claim-id })
)

(define-read-only (get-validator (validator principal))
  (map-get? claim-validators { validator: validator })
)

(define-read-only (get-next-claim-id)
  (var-get next-claim-id)
)

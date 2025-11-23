;; title: RuleBook
;; version: 1.0.0
;; summary: Centralized compliance protocol with oracle-based regulatory scoring
;; description: A compliance protocol that uses oracle feeds to verify and score
;; regulatory adherence across tokenized industries

;; traits
;;

;; token definitions
;;

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-oracle-not-found (err u102))
(define-constant err-entity-not-found (err u103))
(define-constant err-rule-not-found (err u104))
(define-constant err-invalid-score (err u105))
(define-constant err-oracle-inactive (err u106))
(define-constant err-rule-inactive (err u107))
(define-constant err-already-exists (err u108))

;; Compliance score thresholds
(define-constant score-compliant u80)
(define-constant score-warning u50)
(define-constant max-score u100)

;; data vars
(define-data-var oracle-nonce uint u0)
(define-data-var rule-nonce uint u0)
(define-data-var entity-nonce uint u0)

;; data maps

;; Oracle registry - trusted data sources for compliance verification
(define-map oracles
  { oracle-id: uint }
  {
    oracle-address: principal,
    name: (string-ascii 64),
    industry: (string-ascii 32),
    is-active: bool,
    total-reports: uint
  }
)

;; Oracle authorization by address
(define-map oracle-by-address
  { address: principal }
  { oracle-id: uint }
)

;; Compliance rules registry
(define-map rules
  { rule-id: uint }
  {
    name: (string-ascii 64),
    industry: (string-ascii 32),
    description: (string-ascii 256),
    weight: uint,
    is-active: bool
  }
)

;; Entity registry - organizations being scored
(define-map entities
  { entity-id: uint }
  {
    owner: principal,
    name: (string-ascii 64),
    industry: (string-ascii 32),
    registered-at: uint,
    is-active: bool
  }
)

;; Entity lookup by owner
(define-map entity-by-owner
  { owner: principal }
  { entity-id: uint }
)

;; Compliance scores per entity per rule (reported by oracles)
(define-map compliance-scores
  { entity-id: uint, rule-id: uint }
  {
    score: uint,
    oracle-id: uint,
    last-updated: uint,
    report-count: uint
  }
)

;; Aggregate compliance score per entity
(define-map entity-aggregate-scores
  { entity-id: uint }
  {
    total-score: uint,
    rules-evaluated: uint,
    last-updated: uint,
    compliance-status: (string-ascii 16)
  }
)

;; Historical compliance reports
(define-map compliance-history
  { entity-id: uint, report-index: uint }
  {
    rule-id: uint,
    oracle-id: uint,
    score: uint,
    timestamp: uint
  }
)

;; Report count per entity
(define-map entity-report-count
  { entity-id: uint }
  { count: uint }
)

;; public functions

;; Register a new oracle (owner only)
(define-public (register-oracle (oracle-address principal) (name (string-ascii 64)) (industry (string-ascii 32)))
  (let
    (
      (new-oracle-id (+ (var-get oracle-nonce) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? oracle-by-address { address: oracle-address })) err-already-exists)

    (map-set oracles
      { oracle-id: new-oracle-id }
      {
        oracle-address: oracle-address,
        name: name,
        industry: industry,
        is-active: true,
        total-reports: u0
      }
    )
    (map-set oracle-by-address
      { address: oracle-address }
      { oracle-id: new-oracle-id }
    )
    (var-set oracle-nonce new-oracle-id)
    (ok new-oracle-id)
  )
)

;; Deactivate an oracle (owner only)
(define-public (deactivate-oracle (oracle-id uint))
  (let
    (
      (oracle (unwrap! (map-get? oracles { oracle-id: oracle-id }) err-oracle-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (map-set oracles
      { oracle-id: oracle-id }
      (merge oracle { is-active: false })
    )
    (ok true)
  )
)

;; Register a new compliance rule (owner only)
(define-public (register-rule (name (string-ascii 64)) (industry (string-ascii 32)) (description (string-ascii 256)) (weight uint))
  (let
    (
      (new-rule-id (+ (var-get rule-nonce) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= weight u100) err-invalid-score)

    (map-set rules
      { rule-id: new-rule-id }
      {
        name: name,
        industry: industry,
        description: description,
        weight: weight,
        is-active: true
      }
    )
    (var-set rule-nonce new-rule-id)
    (ok new-rule-id)
  )
)

;; Deactivate a rule (owner only)
(define-public (deactivate-rule (rule-id uint))
  (let
    (
      (rule (unwrap! (map-get? rules { rule-id: rule-id }) err-rule-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (map-set rules
      { rule-id: rule-id }
      (merge rule { is-active: false })
    )
    (ok true)
  )
)

;; Register an entity for compliance tracking
(define-public (register-entity (name (string-ascii 64)) (industry (string-ascii 32)))
  (let
    (
      (new-entity-id (+ (var-get entity-nonce) u1))
    )
    (asserts! (is-none (map-get? entity-by-owner { owner: tx-sender })) err-already-exists)

    (map-set entities
      { entity-id: new-entity-id }
      {
        owner: tx-sender,
        name: name,
        industry: industry,
        registered-at: stacks-block-height,
        is-active: true
      }
    )
    (map-set entity-by-owner
      { owner: tx-sender }
      { entity-id: new-entity-id }
    )
    (map-set entity-report-count
      { entity-id: new-entity-id }
      { count: u0 }
    )
    (var-set entity-nonce new-entity-id)
    (ok new-entity-id)
  )
)

;; Submit a compliance score (oracle only)
(define-public (submit-compliance-score (entity-id uint) (rule-id uint) (score uint))
  (let
    (
      (oracle-data (unwrap! (map-get? oracle-by-address { address: tx-sender }) err-not-authorized))
      (oracle-id (get oracle-id oracle-data))
      (oracle (unwrap! (map-get? oracles { oracle-id: oracle-id }) err-oracle-not-found))
      (entity (unwrap! (map-get? entities { entity-id: entity-id }) err-entity-not-found))
      (rule (unwrap! (map-get? rules { rule-id: rule-id }) err-rule-not-found))
      (current-report-data (default-to { count: u0 } (map-get? entity-report-count { entity-id: entity-id })))
      (report-index (get count current-report-data))
      (existing-score (map-get? compliance-scores { entity-id: entity-id, rule-id: rule-id }))
      (new-report-count (+ report-index u1))
    )
    ;; Validations
    (asserts! (get is-active oracle) err-oracle-inactive)
    (asserts! (get is-active rule) err-rule-inactive)
    (asserts! (<= score max-score) err-invalid-score)

    ;; Update compliance score
    (map-set compliance-scores
      { entity-id: entity-id, rule-id: rule-id }
      {
        score: score,
        oracle-id: oracle-id,
        last-updated: stacks-block-height,
        report-count: (+ (default-to u0 (get report-count existing-score)) u1)
      }
    )

    ;; Record in history
    (map-set compliance-history
      { entity-id: entity-id, report-index: report-index }
      {
        rule-id: rule-id,
        oracle-id: oracle-id,
        score: score,
        timestamp: stacks-block-height
      }
    )

    ;; Update report count
    (map-set entity-report-count
      { entity-id: entity-id }
      { count: new-report-count }
    )

    ;; Update oracle stats
    (map-set oracles
      { oracle-id: oracle-id }
      (merge oracle { total-reports: (+ (get total-reports oracle) u1) })
    )

    (ok true)
  )
)

;; Calculate and update aggregate score for an entity
(define-public (calculate-aggregate-score (entity-id uint) (rule-ids (list 20 uint)))
  (let
    (
      (entity (unwrap! (map-get? entities { entity-id: entity-id }) err-entity-not-found))
      (score-data (fold calculate-score-fold rule-ids { entity-id: entity-id, total: u0, count: u0 }))
      (final-score (if (> (get count score-data) u0)
                      (/ (get total score-data) (get count score-data))
                      u0))
      (status (get-compliance-status final-score))
    )

    (map-set entity-aggregate-scores
      { entity-id: entity-id }
      {
        total-score: final-score,
        rules-evaluated: (get count score-data),
        last-updated: stacks-block-height,
        compliance-status: status
      }
    )
    (ok { score: final-score, status: status, rules-evaluated: (get count score-data) })
  )
)

;; read only functions

;; Get oracle details
(define-read-only (get-oracle (oracle-id uint))
  (map-get? oracles { oracle-id: oracle-id })
)

;; Get oracle by address
(define-read-only (get-oracle-by-address (address principal))
  (match (map-get? oracle-by-address { address: address })
    oracle-data (map-get? oracles { oracle-id: (get oracle-id oracle-data) })
    none
  )
)

;; Get rule details
(define-read-only (get-rule (rule-id uint))
  (map-get? rules { rule-id: rule-id })
)

;; Get entity details
(define-read-only (get-entity (entity-id uint))
  (map-get? entities { entity-id: entity-id })
)

;; Get entity by owner
(define-read-only (get-entity-by-owner (owner principal))
  (match (map-get? entity-by-owner { owner: owner })
    entity-data (map-get? entities { entity-id: (get entity-id entity-data) })
    none
  )
)

;; Get compliance score for entity and rule
(define-read-only (get-compliance-score (entity-id uint) (rule-id uint))
  (map-get? compliance-scores { entity-id: entity-id, rule-id: rule-id })
)

;; Get aggregate score for entity
(define-read-only (get-aggregate-score (entity-id uint))
  (map-get? entity-aggregate-scores { entity-id: entity-id })
)

;; Get historical report
(define-read-only (get-compliance-report (entity-id uint) (report-index uint))
  (map-get? compliance-history { entity-id: entity-id, report-index: report-index })
)

;; Get total report count for entity
(define-read-only (get-entity-report-count (entity-id uint))
  (default-to { count: u0 } (map-get? entity-report-count { entity-id: entity-id }))
)

;; Check if an address is an authorized oracle
(define-read-only (is-oracle (address principal))
  (match (map-get? oracle-by-address { address: address })
    oracle-data
      (match (map-get? oracles { oracle-id: (get oracle-id oracle-data) })
        oracle (get is-active oracle)
        false
      )
    false
  )
)

;; Check if entity is compliant
(define-read-only (is-entity-compliant (entity-id uint))
  (match (map-get? entity-aggregate-scores { entity-id: entity-id })
    score-data (>= (get total-score score-data) score-compliant)
    false
  )
)

;; Get current nonces
(define-read-only (get-nonces)
  {
    oracle-nonce: (var-get oracle-nonce),
    rule-nonce: (var-get rule-nonce),
    entity-nonce: (var-get entity-nonce)
  }
)

;; private functions

;; Helper to determine compliance status from score
(define-private (get-compliance-status (score uint))
  (if (>= score score-compliant)
      "compliant"
      (if (>= score score-warning)
          "warning"
          "non-compliant"
      )
  )
)

;; Fold function to calculate aggregate scores
(define-private (calculate-score-fold (rule-id uint) (acc { entity-id: uint, total: uint, count: uint }))
  (match (map-get? compliance-scores { entity-id: (get entity-id acc), rule-id: rule-id })
    score-data
      (match (map-get? rules { rule-id: rule-id })
        rule
          (if (get is-active rule)
            {
              entity-id: (get entity-id acc),
              total: (+ (get total acc) (* (get score score-data) (get weight rule))),
              count: (+ (get count acc) (get weight rule))
            }
            acc
          )
        acc
      )
    acc
  )
)

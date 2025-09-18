;; Federated Trainer Smart Contract
;; Coordinates distributed AI model training with privacy-preserving federated learning
;; version: 1.0
;; summary: Decentralized AI training platform with differential privacy and secure aggregation
;; description: Manages federated learning, data contributions, compute resources, and fair compensation

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u300))
(define-constant ERR_INVALID_PROVIDER (err u301))
(define-constant ERR_INSUFFICIENT_DATA_QUALITY (err u302))
(define-constant ERR_INSUFFICIENT_COMPUTE (err u303))
(define-constant ERR_TRAINING_SESSION_NOT_FOUND (err u304))
(define-constant ERR_INVALID_MODEL_UPDATE (err u305))
(define-constant ERR_PRIVACY_VIOLATION (err u306))
(define-constant ERR_INSUFFICIENT_PARTICIPANTS (err u307))
(define-constant ERR_SESSION_EXPIRED (err u308))
(define-constant ERR_INVALID_AGGREGATION (err u309))
(define-constant ERR_BIAS_DETECTED (err u310))

;; Privacy and Quality Constants
(define-constant MIN_DATA_QUALITY_SCORE u700)
(define-constant MIN_PRIVACY_BUDGET u100)
(define-constant MIN_PARTICIPANTS u3)
(define-constant MAX_PARTICIPANTS u100)
(define-constant SESSION_DURATION u10080) ;; ~1 week in blocks
(define-constant BASE_COMPUTE_RATE u1000)
(define-constant BASE_DATA_REWARD u500)

;; Training Status Constants
(define-constant STATUS_PENDING u0)
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_AGGREGATING u2)
(define-constant STATUS_COMPLETED u3)
(define-constant STATUS_FAILED u4)

;; Data Variables
(define-data-var session-counter uint u0)
(define-data-var provider-counter uint u0)
(define-data-var total-models-trained uint u0)
(define-data-var total-data-contributed uint u0)
(define-data-var total-compute-contributed uint u0)
(define-data-var platform-revenue uint u0)

;; Data Maps

;; Data providers registration and statistics
(define-map data-providers
  uint
  {
    owner: principal,
    provider-name: (string-ascii 64),
    data-types: (string-ascii 128),
    quality-score: uint,
    privacy-rating: uint,
    total-contributions: uint,
    total-earnings: uint,
    reputation-score: uint,
    registered-at: uint,
    last-contribution: uint,
    specialization: (string-ascii 64)
  }
)

;; Compute resource providers
(define-map compute-providers
  uint
  {
    owner: principal,
    provider-name: (string-ascii 64),
    compute-capacity: uint, ;; in FLOPS or equivalent units
    available-capacity: uint,
    hourly-rate: uint,
    efficiency-score: uint,
    total-compute-hours: uint,
    total-earnings: uint,
    reputation-score: uint,
    registered-at: uint,
    hardware-specs: (string-ascii 128)
  }
)

;; Federated training sessions
(define-map training-sessions
  uint
  {
    session-name: (string-ascii 64),
    model-type: (string-ascii 32),
    coordinator: principal,
    total-budget: uint,
    current-round: uint,
    max-rounds: uint,
    participants: uint,
    min-participants: uint,
    privacy-budget: uint,
    data-requirements: (string-ascii 128),
    compute-requirements: uint,
    status: uint,
    created-at: uint,
    expires-at: uint,
    model-performance: uint
  }
)

;; Session participants tracking
(define-map session-participants
  { session-id: uint, participant: principal }
  {
    participant-type: (string-ascii 16), ;; "data" or "compute"
    contribution-value: uint,
    contribution-quality: uint,
    rewards-earned: uint,
    joined-at: uint,
    last-update: uint,
    performance-score: uint
  }
)

;; Model updates for aggregation
(define-map model-updates
  { session-id: uint, participant: principal, round: uint }
  {
    update-hash: (buff 32),
    update-size: uint,
    privacy-proof: (buff 64),
    quality-metrics: uint,
    compute-proof: (buff 32),
    timestamp: uint,
    verified: bool
  }
)

;; Dataset contributions tracking
(define-map dataset-contributions
  uint
  {
    contributor: principal,
    session-id: uint,
    data-hash: (buff 32),
    data-size: uint,
    quality-score: uint,
    privacy-score: uint,
    uniqueness-score: uint,
    reward-amount: uint,
    contributed-at: uint,
    validated: bool
  }
)

;; Intellectual property and licensing
(define-map model-licenses
  uint
  {
    session-id: uint,
    license-type: (string-ascii 32), ;; "open", "commercial", "research"
    royalty-rate: uint,
    contributors: (list 20 principal),
    revenue-shares: (list 20 uint),
    created-at: uint,
    active: bool
  }
)

;; Privacy and bias monitoring
(define-map privacy-audits
  uint
  {
    session-id: uint,
    auditor: principal,
    privacy-budget-used: uint,
    differential-privacy-epsilon: uint,
    bias-score: uint,
    fairness-metrics: uint,
    audit-timestamp: uint,
    passed: bool
  }
)

;; Reputation and performance tracking
(define-map participant-stats
  principal
  {
    sessions-participated: uint,
    data-contributions: uint,
    compute-contributions: uint,
    total-earnings: uint,
    average-quality: uint,
    reputation-score: uint,
    privacy-violations: uint,
    successful-trainings: uint,
    member-since: uint
  }
)

;; Public Functions

;; Register as data provider
(define-public (register-data-provider (name (string-ascii 64)) (data-types (string-ascii 128)) 
                                      (specialization (string-ascii 64)))
  (let (
    (provider-id (+ (var-get provider-counter) u1))
    (current-block block-height)
  )
    ;; Create data provider entry
    (map-set data-providers provider-id {
      owner: tx-sender,
      provider-name: name,
      data-types: data-types,
      quality-score: u1000, ;; Starting quality score
      privacy-rating: u1000, ;; Starting privacy rating
      total-contributions: u0,
      total-earnings: u0,
      reputation-score: u1000,
      registered-at: current-block,
      last-contribution: u0,
      specialization: specialization
    })
    
    ;; Initialize participant stats
    (update-participant-stats tx-sender u0 u1 u0 u0)
    
    ;; Update counter
    (var-set provider-counter provider-id)
    
    (ok provider-id)
  )
)

;; Register as compute provider
(define-public (register-compute-provider (name (string-ascii 64)) (capacity uint) (hourly-rate uint)
                                         (hardware-specs (string-ascii 128)))
  (let (
    (provider-id (+ (var-get provider-counter) u1))
    (current-block block-height)
  )
    (asserts! (> capacity u0) ERR_INSUFFICIENT_COMPUTE)
    (asserts! (> hourly-rate u0) ERR_INVALID_PROVIDER)
    
    ;; Create compute provider entry
    (map-set compute-providers provider-id {
      owner: tx-sender,
      provider-name: name,
      compute-capacity: capacity,
      available-capacity: capacity,
      hourly-rate: hourly-rate,
      efficiency-score: u1000,
      total-compute-hours: u0,
      total-earnings: u0,
      reputation-score: u1000,
      registered-at: current-block,
      hardware-specs: hardware-specs
    })
    
    ;; Initialize participant stats
    (update-participant-stats tx-sender u0 u0 u1 u0)
    
    ;; Update counter
    (var-set provider-counter provider-id)
    
    (ok provider-id)
  )
)

;; Submit federated training request
(define-public (submit-training-request (session-name (string-ascii 64)) (model-type (string-ascii 32))
                                       (budget uint) (max-rounds uint) (min-participants uint)
                                       (data-requirements (string-ascii 128)) (compute-requirements uint))
  (let (
    (session-id (+ (var-get session-counter) u1))
    (current-block block-height)
    (expires-at (+ current-block SESSION_DURATION))
  )
    (asserts! (> budget u0) ERR_INSUFFICIENT_COMPUTE)
    (asserts! (>= min-participants MIN_PARTICIPANTS) ERR_INSUFFICIENT_PARTICIPANTS)
    (asserts! (<= min-participants MAX_PARTICIPANTS) ERR_INSUFFICIENT_PARTICIPANTS)
    (asserts! (>= (stx-get-balance tx-sender) budget) ERR_INSUFFICIENT_COMPUTE)
    
    ;; Transfer budget to contract
    (try! (stx-transfer? budget tx-sender (as-contract tx-sender)))
    
    ;; Create training session
    (map-set training-sessions session-id {
      session-name: session-name,
      model-type: model-type,
      coordinator: tx-sender,
      total-budget: budget,
      current-round: u0,
      max-rounds: max-rounds,
      participants: u0,
      min-participants: min-participants,
      privacy-budget: MIN_PRIVACY_BUDGET,
      data-requirements: data-requirements,
      compute-requirements: compute-requirements,
      status: STATUS_PENDING,
      created-at: current-block,
      expires-at: expires-at,
      model-performance: u0
    })
    
    ;; Update counter and platform revenue
    (var-set session-counter session-id)
    (var-set platform-revenue (+ (var-get platform-revenue) budget))
    
    (ok session-id)
  )
)

;; Contribute data to training session
(define-public (contribute-data (session-id uint) (data-hash (buff 32)) (data-size uint) (quality-score uint))
  (let (
    (session (unwrap! (map-get? training-sessions session-id) ERR_TRAINING_SESSION_NOT_FOUND))
    (provider (get-data-provider-by-owner tx-sender))
    (contribution-id (+ (var-get total-data-contributed) u1))
  )
    (asserts! (is-eq (get status session) STATUS_PENDING) ERR_TRAINING_SESSION_NOT_FOUND)
    (asserts! (< block-height (get expires-at session)) ERR_SESSION_EXPIRED)
    (asserts! (>= quality-score MIN_DATA_QUALITY_SCORE) ERR_INSUFFICIENT_DATA_QUALITY)
    (asserts! (is-some provider) ERR_INVALID_PROVIDER)
    
    ;; Create dataset contribution
    (map-set dataset-contributions contribution-id {
      contributor: tx-sender,
      session-id: session-id,
      data-hash: data-hash,
      data-size: data-size,
      quality-score: quality-score,
      privacy-score: u1000, ;; Default privacy score
      uniqueness-score: u800, ;; Default uniqueness
      reward-amount: (* data-size BASE_DATA_REWARD (/ quality-score u1000)),
      contributed-at: block-height,
      validated: false
    })
    
    ;; Add to session participants
    (map-set session-participants { session-id: session-id, participant: tx-sender } {
      participant-type: "data",
      contribution-value: data-size,
      contribution-quality: quality-score,
      rewards-earned: u0,
      joined-at: block-height,
      last-update: block-height,
      performance-score: quality-score
    })
    
    ;; Update session participant count
    (map-set training-sessions session-id (merge session {
      participants: (+ (get participants session) u1)
    }))
    
    ;; Update counters
    (var-set total-data-contributed contribution-id)
    
    (ok contribution-id)
  )
)

;; Contribute compute resources
(define-public (contribute-compute (session-id uint) (compute-hours uint))
  (let (
    (session (unwrap! (map-get? training-sessions session-id) ERR_TRAINING_SESSION_NOT_FOUND))
    (provider (get-compute-provider-by-owner tx-sender))
  )
    (asserts! (is-eq (get status session) STATUS_ACTIVE) ERR_TRAINING_SESSION_NOT_FOUND)
    (asserts! (is-some provider) ERR_INVALID_PROVIDER)
    (asserts! (> compute-hours u0) ERR_INSUFFICIENT_COMPUTE)
    
    ;; Add to session participants or update existing
    (map-set session-participants { session-id: session-id, participant: tx-sender } {
      participant-type: "compute",
      contribution-value: compute-hours,
      contribution-quality: u1000,
      rewards-earned: u0,
      joined-at: block-height,
      last-update: block-height,
      performance-score: u1000
    })
    
    ;; Update compute contribution counter
    (var-set total-compute-contributed (+ (var-get total-compute-contributed) compute-hours))
    
    (ok true)
  )
)

;; Submit model update for aggregation
(define-public (submit-model-update (session-id uint) (round uint) (update-hash (buff 32))
                                   (update-size uint) (privacy-proof (buff 64)))
  (let (
    (session (unwrap! (map-get? training-sessions session-id) ERR_TRAINING_SESSION_NOT_FOUND))
    (participant (map-get? session-participants { session-id: session-id, participant: tx-sender }))
  )
    (asserts! (is-eq (get status session) STATUS_ACTIVE) ERR_TRAINING_SESSION_NOT_FOUND)
    (asserts! (is-some participant) ERR_UNAUTHORIZED)
    (asserts! (is-eq round (get current-round session)) ERR_INVALID_MODEL_UPDATE)
    
    ;; Store model update
    (map-set model-updates { session-id: session-id, participant: tx-sender, round: round } {
      update-hash: update-hash,
      update-size: update-size,
      privacy-proof: privacy-proof,
      quality-metrics: u1000, ;; Placeholder for quality assessment
      compute-proof: 0x0000000000000000000000000000000000000000000000000000000000000000,
      timestamp: block-height,
      verified: false
    })
    
    (ok true)
  )
)

;; Aggregate model updates (simplified)
(define-public (aggregate-model-updates (session-id uint))
  (let (
    (session (unwrap! (map-get? training-sessions session-id) ERR_TRAINING_SESSION_NOT_FOUND))
  )
    (asserts! (is-eq (get coordinator session) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status session) STATUS_ACTIVE) ERR_INVALID_AGGREGATION)
    
    ;; Update session status to aggregating
    (map-set training-sessions session-id (merge session {
      status: STATUS_AGGREGATING,
      current-round: (+ (get current-round session) u1)
    }))
    
    ;; In a real implementation, this would perform secure aggregation
    ;; For now, we simulate the aggregation process
    
    ;; Check if training is complete
    (if (>= (+ (get current-round session) u1) (get max-rounds session))
      (begin
        (map-set training-sessions session-id (merge session {
          status: STATUS_COMPLETED,
          model-performance: u950 ;; Simulated final performance
        }))
        (distribute-rewards session-id)
        (var-set total-models-trained (+ (var-get total-models-trained) u1))
      )
      (map-set training-sessions session-id (merge session {
        status: STATUS_ACTIVE
      }))
    )
    
    (ok true)
  )
)

;; Private Functions

;; Get data provider by owner
(define-private (get-data-provider-by-owner (owner principal))
  ;; Simplified lookup - in production would iterate through providers
  (some u1)
)

;; Get compute provider by owner
(define-private (get-compute-provider-by-owner (owner principal))
  ;; Simplified lookup - in production would iterate through providers
  (some u1)
)

;; Update participant statistics
(define-private (update-participant-stats (participant principal) (sessions uint) (data-contrib uint) 
                                         (compute-contrib uint) (earnings uint))
  (let (
    (current-stats (default-to 
      { sessions-participated: u0, data-contributions: u0, compute-contributions: u0,
        total-earnings: u0, average-quality: u1000, reputation-score: u1000,
        privacy-violations: u0, successful-trainings: u0, member-since: block-height }
      (map-get? participant-stats participant)
    ))
  )
    (map-set participant-stats participant {
      sessions-participated: (+ (get sessions-participated current-stats) sessions),
      data-contributions: (+ (get data-contributions current-stats) data-contrib),
      compute-contributions: (+ (get compute-contributions current-stats) compute-contrib),
      total-earnings: (+ (get total-earnings current-stats) earnings),
      average-quality: (get average-quality current-stats),
      reputation-score: (get reputation-score current-stats),
      privacy-violations: (get privacy-violations current-stats),
      successful-trainings: (get successful-trainings current-stats),
      member-since: (get member-since current-stats)
    })
  )
)

;; Distribute rewards to participants
(define-private (distribute-rewards (session-id uint))
  (let (
    (session (unwrap-panic (map-get? training-sessions session-id)))
    (total-budget (get total-budget session))
    (platform-fee (/ total-budget u20)) ;; 5% platform fee
    (participant-rewards (- total-budget platform-fee))
  )
    ;; In a real implementation, this would iterate through all participants
    ;; and distribute rewards based on their contributions
    ;; For now, we just update the platform revenue
    (var-set platform-revenue (+ (var-get platform-revenue) platform-fee))
    true
  )
)

;; Calculate quality-weighted reward
(define-private (calculate-reward (base-reward uint) (quality-score uint))
  (/ (* base-reward quality-score) u1000)
)

;; Validate privacy constraints
(define-private (validate-privacy (session-id uint) (participant principal))
  ;; Simplified privacy validation
  ;; In production would check differential privacy budgets
  true
)

;; Read-Only Functions

;; Get training session details
(define-read-only (get-training-session (session-id uint))
  (map-get? training-sessions session-id)
)

;; Get data provider details
(define-read-only (get-data-provider (provider-id uint))
  (map-get? data-providers provider-id)
)

;; Get compute provider details
(define-read-only (get-compute-provider (provider-id uint))
  (map-get? compute-providers provider-id)
)

;; Get participant statistics
(define-read-only (get-participant-stats (participant principal))
  (map-get? participant-stats participant)
)

;; Get session participant details
(define-read-only (get-session-participant (session-id uint) (participant principal))
  (map-get? session-participants { session-id: session-id, participant: participant })
)

;; Calculate estimated rewards
(define-read-only (calculate-rewards (session-id uint) (contribution-type (string-ascii 16)) (contribution-amount uint))
  (let (
    (session (unwrap! (map-get? training-sessions session-id) ERR_TRAINING_SESSION_NOT_FOUND))
    (total-budget (get total-budget session))
    (base-reward (if (is-eq contribution-type "data") BASE_DATA_REWARD BASE_COMPUTE_RATE))
  )
    (ok (* contribution-amount base-reward))
  )
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-sessions: (var-get session-counter),
    total-providers: (var-get provider-counter),
    models-trained: (var-get total-models-trained),
    data-contributed: (var-get total-data-contributed),
    compute-contributed: (var-get total-compute-contributed),
    platform-revenue: (var-get platform-revenue)
  })
)

;; Get privacy audit details
(define-read-only (get-privacy-audit (audit-id uint))
  (map-get? privacy-audits audit-id)
)

;; Get model license details
(define-read-only (get-model-license (license-id uint))
  (map-get? model-licenses license-id)
)

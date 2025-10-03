;; Cynicism Defragmenter Contract
;; Reorganizes scattered optimistic thoughts and rebuilds corrupted hope databases

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-already-active (err u104))
(define-constant err-not-active (err u105))
(define-constant err-invalid-status (err u106))

;; Data Variables
(define-data-var defrag-fee uint u50)
(define-data-var total-sessions uint u0)
(define-data-var active-sessions uint u0)
(define-data-var wonder-tokens-distributed uint u0)

;; Data Maps
(define-map user-sessions
  { user: principal }
  {
    session-id: uint,
    status: (string-ascii 20),
    cynicism-level: uint,
    optimism-score: uint,
    hope-fragments: uint,
    start-block: uint,
    last-activity: uint,
    tokens-spent: uint,
    progress-percentage: uint
  }
)

(define-map session-logs
  { session-id: uint, log-id: uint }
  {
    action: (string-ascii 50),
    timestamp: uint,
    value-before: uint,
    value-after: uint,
    notes: (string-ascii 200)
  }
)

(define-map hope-database-fragments
  { user: principal, fragment-id: uint }
  {
    fragment-type: (string-ascii 30),
    integrity: uint,
    recovery-status: (string-ascii 20),
    emotional-weight: uint,
    memory-cluster: (string-ascii 100)
  }
)

(define-map user-stats
  { user: principal }
  {
    total-sessions: uint,
    successful-defrags: uint,
    total-tokens-spent: uint,
    avg-cynicism-reduction: uint,
    wonder-level: uint,
    last-session: uint
  }
)

;; Read-only functions
(define-read-only (get-defrag-status (user principal))
  (ok (map-get? user-sessions { user: user }))
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

(define-read-only (get-session-log (session-id uint) (log-id uint))
  (ok (map-get? session-logs { session-id: session-id, log-id: log-id }))
)

(define-read-only (get-hope-fragment (user principal) (fragment-id uint))
  (ok (map-get? hope-database-fragments { user: user, fragment-id: fragment-id }))
)

(define-read-only (get-contract-stats)
  (ok {
    total-sessions: (var-get total-sessions),
    active-sessions: (var-get active-sessions),
    defrag-fee: (var-get defrag-fee),
    wonder-tokens-distributed: (var-get wonder-tokens-distributed)
  })
)

(define-read-only (calculate-defrag-cost (cynicism-level uint))
  (let (
    (base-cost (var-get defrag-fee))
    (complexity-multiplier (if (> cynicism-level u75) u3 (if (> cynicism-level u50) u2 u1)))
  )
    (ok (* base-cost complexity-multiplier))
  )
)

;; Public functions
(define-public (start-defrag (cynicism-level uint))
  (let (
    (user tx-sender)
    (existing-session (map-get? user-sessions { user: user }))
    (session-id (+ (var-get total-sessions) u1))
    (defrag-cost (unwrap! (calculate-defrag-cost cynicism-level) (err u107)))
  )
    ;; Check if user already has an active session
    (asserts! (is-none existing-session) err-already-active)
    
    ;; Validate cynicism level
    (asserts! (and (>= cynicism-level u1) (<= cynicism-level u100)) err-invalid-amount)
    
    ;; Create new session
    (map-set user-sessions
      { user: user }
      {
        session-id: session-id,
        status: "initializing",
        cynicism-level: cynicism-level,
        optimism-score: (- u100 cynicism-level),
        hope-fragments: u0,
        start-block: block-height,
        last-activity: block-height,
        tokens-spent: defrag-cost,
        progress-percentage: u0
      }
    )
    
    ;; Update counters
    (var-set total-sessions session-id)
    (var-set active-sessions (+ (var-get active-sessions) u1))
    
    ;; Log session start
    (map-set session-logs
      { session-id: session-id, log-id: u1 }
      {
        action: "session-started",
        timestamp: block-height,
        value-before: u0,
        value-after: cynicism-level,
        notes: "Cynicism defragmentation session initialized"
      }
    )
    
    (ok session-id)
  )
)

(define-public (process-thought-fragment (fragment-type (string-ascii 30)) (emotional-weight uint))
  (let (
    (user tx-sender)
    (session (unwrap! (map-get? user-sessions { user: user }) err-not-found))
    (session-id (get session-id session))
    (current-fragments (get hope-fragments session))
    (new-fragment-count (+ current-fragments u1))
  )
    ;; Check if session is active
    (asserts! (is-eq (get status session) "active") err-not-active)
    
    ;; Validate emotional weight
    (asserts! (and (>= emotional-weight u1) (<= emotional-weight u100)) err-invalid-amount)
    
    ;; Create hope fragment
    (map-set hope-database-fragments
      { user: user, fragment-id: new-fragment-count }
      {
        fragment-type: fragment-type,
        integrity: (+ u50 (/ emotional-weight u2)),
        recovery-status: "processing",
        emotional-weight: emotional-weight,
        memory-cluster: "reconstructing"
      }
    )
    
    ;; Update session with new fragment
    (map-set user-sessions
      { user: user }
      (merge session {
        hope-fragments: new-fragment-count,
        last-activity: block-height,
        progress-percentage: (if (> (+ (get progress-percentage session) (/ emotional-weight u10)) u100) u100 (+ (get progress-percentage session) (/ emotional-weight u10)))
      })
    )
    
    ;; Log fragment processing
    (map-set session-logs
      { session-id: session-id, log-id: (+ current-fragments u2) }
      {
        action: "fragment-processed",
        timestamp: block-height,
        value-before: current-fragments,
        value-after: new-fragment-count,
        notes: fragment-type
      }
    )
    
    (ok new-fragment-count)
  )
)

(define-public (activate-session)
  (let (
    (user tx-sender)
    (session (unwrap! (map-get? user-sessions { user: user }) err-not-found))
  )
    ;; Check if session can be activated
    (asserts! (is-eq (get status session) "initializing") err-invalid-status)
    
    ;; Activate session
    (map-set user-sessions
      { user: user }
      (merge session {
        status: "active",
        last-activity: block-height
      })
    )
    
    (ok true)
  )
)

(define-public (complete-defragmentation)
  (let (
    (user tx-sender)
    (session (unwrap! (map-get? user-sessions { user: user }) err-not-found))
    (session-id (get session-id session))
    (initial-cynicism (get cynicism-level session))
    (fragments-recovered (get hope-fragments session))
    (cynicism-reduction (if (> (* fragments-recovered u5) u50) u50 (* fragments-recovered u5)))
    (final-cynicism (if (> initial-cynicism cynicism-reduction) 
                      (- initial-cynicism cynicism-reduction) 
                      u0))
    (wonder-tokens-earned (+ u10 fragments-recovered))
  )
    ;; Check if session is active
    (asserts! (is-eq (get status session) "active") err-not-active)
    
    ;; Complete session
    (map-set user-sessions
      { user: user }
      (merge session {
        status: "completed",
        cynicism-level: final-cynicism,
        optimism-score: (- u100 final-cynicism),
        progress-percentage: u100,
        last-activity: block-height
      })
    )
    
    ;; Update user stats
    (let (
      (current-stats (default-to 
        { total-sessions: u0, successful-defrags: u0, total-tokens-spent: u0, 
          avg-cynicism-reduction: u0, wonder-level: u0, last-session: u0 }
        (map-get? user-stats { user: user })
      ))
    )
      (map-set user-stats
        { user: user }
        {
          total-sessions: (+ (get total-sessions current-stats) u1),
          successful-defrags: (+ (get successful-defrags current-stats) u1),
          total-tokens-spent: (+ (get total-tokens-spent current-stats) (get tokens-spent session)),
          avg-cynicism-reduction: (/ (+ (* (get avg-cynicism-reduction current-stats) 
                                          (get successful-defrags current-stats))
                                        cynicism-reduction)
                                     (+ (get successful-defrags current-stats) u1)),
          wonder-level: (if (> (+ (get wonder-level current-stats) (/ wonder-tokens-earned u2)) u100) u100 (+ (get wonder-level current-stats) (/ wonder-tokens-earned u2))),
          last-session: block-height
        }
      )
    )
    
    ;; Update global counters
    (var-set active-sessions (- (var-get active-sessions) u1))
    (var-set wonder-tokens-distributed (+ (var-get wonder-tokens-distributed) wonder-tokens-earned))
    
    ;; Log completion
    (map-set session-logs
      { session-id: session-id, log-id: (+ (get hope-fragments session) u10) }
      {
        action: "session-completed",
        timestamp: block-height,
        value-before: initial-cynicism,
        value-after: final-cynicism,
        notes: "Defragmentation successfully completed"
      }
    )
    
    (ok {
      cynicism-reduction: cynicism-reduction,
      final-cynicism-level: final-cynicism,
      wonder-tokens-earned: wonder-tokens-earned,
      fragments-recovered: fragments-recovered
    })
  )
)

;; Admin functions
(define-public (set-defrag-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-fee u0) err-invalid-amount)
    (var-set defrag-fee new-fee)
    (ok true)
  )
)

(define-public (emergency-reset-session (user principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete user-sessions { user: user })
    (var-set active-sessions (- (var-get active-sessions) u1))
    (ok true)
  )
)
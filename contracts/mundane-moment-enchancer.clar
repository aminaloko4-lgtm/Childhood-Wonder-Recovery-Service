;; Mundane Moment Enchancer Contract
;; Applies wonder filters to everyday experiences and restores magical properties

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-insufficient-wonder (err u203))
(define-constant err-moment-exists (err u204))
(define-constant err-enhancement-failed (err u205))
(define-constant err-invalid-filter (err u206))

;; Data Variables
(define-data-var enhancement-fee uint u25)
(define-data-var total-moments uint u0)
(define-data-var enhanced-moments uint u0)
(define-data-var magic-multiplier uint u2)

;; Data Maps
(define-map enhanced-experiences
  { user: principal, moment-id: uint }
  {
    original-description: (string-ascii 200),
    enhanced-description: (string-ascii 300),
    wonder-level: uint,
    magic-intensity: uint,
    enhancement-date: uint,
    filter-type: (string-ascii 50),
    curiosity-score: uint,
    emotional-impact: uint
  }
)

(define-map user-wonder-profile
  { user: principal }
  {
    total-enhanced-moments: uint,
    wonder-tokens-earned: uint,
    average-magic-intensity: uint,
    favorite-filter: (string-ascii 50),
    curiosity-level: uint,
    imagination-power: uint
  }
)

(define-map wonder-filters
  { filter-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    magic-boost: uint,
    wonder-cost: uint,
    rarity: (string-ascii 20),
    unlock-level: uint
  }
)

;; Initialize default wonder filters
(map-set wonder-filters { filter-id: u1 }
  {
    name: "Rainbow Vision",
    description: "Adds vibrant colors and sparkles to ordinary sights",
    magic-boost: u15,
    wonder-cost: u10,
    rarity: "common",
    unlock-level: u1
  }
)

(map-set wonder-filters { filter-id: u2 }
  {
    name: "Time Slow Motion",
    description: "Makes fleeting moments feel eternal and precious",
    magic-boost: u25,
    wonder-cost: u20,
    rarity: "uncommon",
    unlock-level: u10
  }
)

(map-set wonder-filters { filter-id: u3 }
  {
    name: "Secret Stories",
    description: "Reveals hidden narratives in everyday objects",
    magic-boost: u35,
    wonder-cost: u35,
    rarity: "rare",
    unlock-level: u25
  }
)

;; Read-only functions
(define-read-only (get-enhanced-moment (user principal) (moment-id uint))
  (ok (map-get? enhanced-experiences { user: user, moment-id: moment-id }))
)

(define-read-only (get-user-wonder-profile (user principal))
  (ok (map-get? user-wonder-profile { user: user }))
)

(define-read-only (get-wonder-filter (filter-id uint))
  (ok (map-get? wonder-filters { filter-id: filter-id }))
)

(define-read-only (calculate-enhancement-cost (filter-id uint) (intensity uint))
  (let (
    (filter-data (unwrap! (map-get? wonder-filters { filter-id: filter-id }) (err u404)))
    (base-cost (get wonder-cost filter-data))
    (intensity-multiplier (if (< (/ intensity u20) u1) u1 (/ intensity u20)))
  )
    (ok (* base-cost intensity-multiplier))
  )
)

(define-read-only (get-contract-stats)
  (ok {
    total-moments: (var-get total-moments),
    enhanced-moments: (var-get enhanced-moments),
    enhancement-fee: (var-get enhancement-fee)
  })
)

(define-read-only (get-user-enhanced-moments (user principal))
  (let (
    (profile (map-get? user-wonder-profile { user: user }))
  )
    (match profile
      some-profile (ok (get total-enhanced-moments some-profile))
      (ok u0)
    )
  )
)

;; Public functions
(define-public (enhance-moment (description (string-ascii 200)) (filter-id uint) (desired-intensity uint))
  (let (
    (user tx-sender)
    (moment-id (+ (var-get total-moments) u1))
    (filter-data (unwrap! (map-get? wonder-filters { filter-id: filter-id }) err-invalid-filter))
    (enhancement-cost (unwrap! (calculate-enhancement-cost filter-id desired-intensity) err-invalid-input))
    (magic-intensity (if (> (+ (get magic-boost filter-data) desired-intensity) u100) u100 (+ (get magic-boost filter-data) desired-intensity)))
    (wonder-gained (+ u10 (/ magic-intensity u5)))
  )
    ;; Validate inputs
    (asserts! (and (>= desired-intensity u1) (<= desired-intensity u100)) err-invalid-input)
    (asserts! (>= (len description) u10) err-invalid-input)
    
    ;; Check if user has sufficient wonder level for this filter
    (let (
      (user-profile (default-to
        { total-enhanced-moments: u0, wonder-tokens-earned: u0, average-magic-intensity: u0,
          favorite-filter: "", curiosity-level: u1, imagination-power: u1 }
        (map-get? user-wonder-profile { user: user })
      ))
    )
      (asserts! (>= (get curiosity-level user-profile) (get unlock-level filter-data)) err-insufficient-wonder)
    
      ;; Create enhanced experience
      (map-set enhanced-experiences
        { user: user, moment-id: moment-id }
        {
          original-description: description,
          enhanced-description: (concat description " ** [Enhanced with magical wonder]"),
          wonder-level: wonder-gained,
          magic-intensity: magic-intensity,
          enhancement-date: block-height,
          filter-type: (get name filter-data),
          curiosity-score: (+ u50 (/ desired-intensity u2)),
          emotional-impact: (if (> (+ u30 magic-intensity) u100) u100 (+ u30 magic-intensity))
        }
      )
      
      ;; Update user profile
      (map-set user-wonder-profile
        { user: user }
        {
          total-enhanced-moments: (+ (get total-enhanced-moments user-profile) u1),
          wonder-tokens-earned: (+ (get wonder-tokens-earned user-profile) wonder-gained),
          average-magic-intensity: (/ (+ (* (get average-magic-intensity user-profile) 
                                           (get total-enhanced-moments user-profile))
                                         magic-intensity)
                                      (+ (get total-enhanced-moments user-profile) u1)),
          favorite-filter: (get name filter-data),
          curiosity-level: (if (> (+ (get curiosity-level user-profile) (/ wonder-gained u10)) u100) u100 (+ (get curiosity-level user-profile) (/ wonder-gained u10))),
          imagination-power: (if (> (+ (get imagination-power user-profile) (/ magic-intensity u20)) u100) u100 (+ (get imagination-power user-profile) (/ magic-intensity u20)))
        }
      )
      
      ;; Update global counters
      (var-set total-moments moment-id)
      (var-set enhanced-moments (+ (var-get enhanced-moments) u1))
      
      (ok {
        moment-id: moment-id,
        magic-intensity: magic-intensity,
        wonder-gained: wonder-gained,
        enhancement-cost: enhancement-cost
      })
    )
  )
)

(define-public (share-enhanced-moment (moment-id uint) (recipient principal))
  (let (
    (user tx-sender)
    (moment (unwrap! (map-get? enhanced-experiences { user: user, moment-id: moment-id }) err-not-found))
    (wonder-level (get wonder-level moment))
  )
    ;; Check if moment is shareable enough
    (asserts! (>= wonder-level u20) err-insufficient-wonder)
    
    ;; Award sharing bonus to both user and recipient
    (let (
      (sharing-bonus (/ wonder-level u5))
      (user-profile (unwrap! (map-get? user-wonder-profile { user: user }) err-not-found))
      (recipient-profile (default-to
        { total-enhanced-moments: u0, wonder-tokens-earned: u0, average-magic-intensity: u0,
          favorite-filter: "", curiosity-level: u1, imagination-power: u1 }
        (map-get? user-wonder-profile { user: recipient })
      ))
    )
      ;; Update sharer profile
      (map-set user-wonder-profile
        { user: user }
        (merge user-profile {
          wonder-tokens-earned: (+ (get wonder-tokens-earned user-profile) sharing-bonus)
        })
      )
      
      ;; Update recipient profile
      (map-set user-wonder-profile
        { user: recipient }
        (merge recipient-profile {
          wonder-tokens-earned: (+ (get wonder-tokens-earned recipient-profile) (/ sharing-bonus u2)),
          curiosity-level: (if (> (+ (get curiosity-level recipient-profile) u1) u100) u100 (+ (get curiosity-level recipient-profile) u1))
        })
      )
      
      (ok sharing-bonus)
    )
  )
)

;; Admin functions
(define-public (add-wonder-filter (name (string-ascii 50)) (description (string-ascii 200)) 
                                 (magic-boost uint) (wonder-cost uint) (rarity (string-ascii 20)) (unlock-level uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let (
      (new-filter-id (+ (var-get total-moments) u1000)) ;; Use high numbers for admin-created filters
    )
      (map-set wonder-filters
        { filter-id: new-filter-id }
        {
          name: name,
          description: description,
          magic-boost: magic-boost,
          wonder-cost: wonder-cost,
          rarity: rarity,
          unlock-level: unlock-level
        }
      )
      (ok new-filter-id)
    )
  )
)

(define-public (set-enhancement-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-fee u0) err-invalid-input)
    (var-set enhancement-fee new-fee)
    (ok true)
  )
)
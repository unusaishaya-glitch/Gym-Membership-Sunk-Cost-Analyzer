;; Excuse Authenticity Validator
;; Rates the believability of workout cancellation reasons

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))

;; Excuse categories
(define-constant category-work "Work Emergency")
(define-constant category-illness "Illness")
(define-constant category-weather "Weather")
(define-constant category-tired "Just Tired")
(define-constant category-social "Social Commitment")
(define-constant category-other "Other")

;; Base believability scores by category
(define-constant base-score-work u70)
(define-constant base-score-illness u60)
(define-constant base-score-weather u50)
(define-constant base-score-tired u20)
(define-constant base-score-social u40)
(define-constant base-score-other u30)

;; Data variables
(define-data-var next-excuse-id uint u1)

;; Data maps
(define-map excuse-records
  uint
  {
    member: principal,
    category: (string-ascii 50),
    description: (string-ascii 200),
    believability-score: uint,
    timestamp: uint,
    day-of-week: uint,
    was-flagged: bool
  }
)

(define-map member-excuse-count
  principal
  uint
)

(define-map category-usage-count
  { member: principal, category: (string-ascii 50) }
  uint
)

(define-map member-total-excuses
  principal
  uint
)

(define-map monday-excuse-count
  principal
  uint
)

(define-map member-credibility-score
  principal
  uint
)

(define-map excuse-pattern-flags
  { member: principal, pattern: (string-ascii 100) }
  uint
)

;; Read-only functions

(define-read-only (get-excuse-record (excuse-id uint))
  (ok (map-get? excuse-records excuse-id))
)

(define-read-only (get-member-excuse-count (member principal))
  (ok (default-to u0 (map-get? member-total-excuses member)))
)

(define-read-only (get-category-usage (member principal) (category (string-ascii 50)))
  (ok (default-to u0 (map-get? category-usage-count { member: member, category: category })))
)

(define-read-only (get-credibility-score (member principal))
  (ok (default-to u100 (map-get? member-credibility-score member)))
)

(define-read-only (get-monday-excuse-count (member principal))
  (ok (default-to u0 (map-get? monday-excuse-count member)))
)

(define-read-only (get-base-score-for-category (category (string-ascii 50)))
  (if (is-eq category category-work)
    base-score-work
    (if (is-eq category category-illness)
      base-score-illness
      (if (is-eq category category-weather)
        base-score-weather
        (if (is-eq category category-tired)
          base-score-tired
          (if (is-eq category category-social)
            base-score-social
            base-score-other
          )
        )
      )
    )
  )
)

(define-read-only (calculate-excuse-diversity (member principal))
  (let
    (
      (total-excuses (default-to u0 (map-get? member-total-excuses member)))
      (work-count (default-to u0 (map-get? category-usage-count { member: member, category: category-work })))
      (illness-count (default-to u0 (map-get? category-usage-count { member: member, category: category-illness })))
      (weather-count (default-to u0 (map-get? category-usage-count { member: member, category: category-weather })))
      (tired-count (default-to u0 (map-get? category-usage-count { member: member, category: category-tired })))
      (social-count (default-to u0 (map-get? category-usage-count { member: member, category: category-social })))
      (categories-used (+ 
        (if (> work-count u0) u1 u0)
        (+ (if (> illness-count u0) u1 u0)
          (+ (if (> weather-count u0) u1 u0)
            (+ (if (> tired-count u0) u1 u0)
              (if (> social-count u0) u1 u0)
            )
          )
        )
      ))
    )
    (if (is-eq total-excuses u0)
      (ok u0)
      (ok (/ (* categories-used u100) u6))
    )
  )
)

;; Private functions

(define-private (min-uint (a uint) (b uint))
  (if (< a b) a b)
)

(define-private (calculate-believability 
  (base-score uint) 
  (category-count uint) 
  (total-excuses uint)
  (credibility uint)
  (is-monday bool))
  (let
    (
      ;; Reduce score based on overuse of category
      (category-penalty (if (> category-count u3)
        (min-uint u30 (* (- category-count u3) u5))
        u0
      ))
      ;; Reduce score for many total excuses
      (frequency-penalty (if (> total-excuses u10)
        (min-uint u20 (* (- total-excuses u10) u2))
        u0
      ))
      ;; Monday excuse penalty
      (monday-penalty (if is-monday u15 u0))
      ;; Apply credibility multiplier
      (base-adjusted (- base-score (+ category-penalty (+ frequency-penalty monday-penalty))))
      (final-score (* base-adjusted credibility))
    )
    (/ final-score u100)
  )
)

;; Public functions

(define-public (initialize-member)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? member-credibility-score caller)) err-already-exists)
    
    (map-set member-credibility-score caller u100)
    (map-set member-total-excuses caller u0)
    (map-set monday-excuse-count caller u0)
    
    (ok true)
  )
)

(define-public (submit-excuse 
  (category (string-ascii 50)) 
  (description (string-ascii 200))
  (day-of-week uint))
  (let
    (
      (caller tx-sender)
      (excuse-id (var-get next-excuse-id))
      (category-count (default-to u0 (map-get? category-usage-count { member: caller, category: category })))
      (total-excuses (default-to u0 (map-get? member-total-excuses caller)))
      (credibility (default-to u100 (map-get? member-credibility-score caller)))
      (is-monday (is-eq day-of-week u1))
      (monday-count (default-to u0 (map-get? monday-excuse-count caller)))
      (base-score (get-base-score-for-category category))
      (believability (calculate-believability base-score category-count total-excuses credibility is-monday))
      (is-flagged (or (> category-count u5) (and is-monday (> monday-count u3))))
    )
    ;; Ensure member is initialized
    (if (is-none (map-get? member-credibility-score caller))
      (begin
        (map-set member-credibility-score caller u100)
        (map-set member-total-excuses caller u0)
        (map-set monday-excuse-count caller u0)
      )
      true
    )
    
    ;; Validate inputs
    (asserts! (> day-of-week u0) err-invalid-input)
    (asserts! (<= day-of-week u7) err-invalid-input)
    
    ;; Record the excuse
    (map-set excuse-records excuse-id {
      member: caller,
      category: category,
      description: description,
      believability-score: believability,
      timestamp: stacks-block-height,
      day-of-week: day-of-week,
      was-flagged: is-flagged
    })
    
    ;; Update counters
    (map-set category-usage-count 
      { member: caller, category: category }
      (+ category-count u1)
    )
    
    (map-set member-total-excuses caller (+ total-excuses u1))
    
    (if is-monday
      (map-set monday-excuse-count caller (+ monday-count u1))
      true
    )
    
    ;; Update credibility score (decay over time with bad excuses)
    (if (< believability u30)
      (map-set member-credibility-score caller
        (if (> credibility u10) (- credibility u5) u5)
      )
      true
    )
    
    (var-set next-excuse-id (+ excuse-id u1))
    
    (ok { excuse-id: excuse-id, believability: believability, flagged: is-flagged })
  )
)

(define-public (flag-suspicious-pattern (pattern (string-ascii 100)))
  (let
    (
      (caller tx-sender)
      (current-flags (default-to u0 (map-get? excuse-pattern-flags { member: caller, pattern: pattern })))
    )
    (map-set excuse-pattern-flags
      { member: caller, pattern: pattern }
      (+ current-flags u1)
    )
    
    (ok (+ current-flags u1))
  )
)

(define-public (update-credibility (adjustment int))
  (let
    (
      (caller tx-sender)
      (current-credibility (default-to u100 (map-get? member-credibility-score caller)))
      (new-credibility-int (+ (to-int current-credibility) adjustment))
      (new-credibility (if (< new-credibility-int 0)
        u0
        (if (> new-credibility-int 100)
          u100
          (to-uint new-credibility-int)
        )
      ))
    )
    (map-set member-credibility-score caller new-credibility)
    
    (ok new-credibility)
  )
)

(define-public (reset-member-stats)
  (let
    (
      (caller tx-sender)
    )
    (map-set member-total-excuses caller u0)
    (map-set monday-excuse-count caller u0)
    (map-set member-credibility-score caller u100)
    
    ;; Reset category counts
    (map-set category-usage-count { member: caller, category: category-work } u0)
    (map-set category-usage-count { member: caller, category: category-illness } u0)
    (map-set category-usage-count { member: caller, category: category-weather } u0)
    (map-set category-usage-count { member: caller, category: category-tired } u0)
    (map-set category-usage-count { member: caller, category: category-social } u0)
    (map-set category-usage-count { member: caller, category: category-other } u0)
    
    (ok true)
  )
)

(define-public (get-excuse-analysis (member principal))
  (let
    (
      (total-excuses (default-to u0 (map-get? member-total-excuses member)))
      (monday-excuses (default-to u0 (map-get? monday-excuse-count member)))
      (credibility (default-to u100 (map-get? member-credibility-score member)))
      (work-usage (default-to u0 (map-get? category-usage-count { member: member, category: category-work })))
      (illness-usage (default-to u0 (map-get? category-usage-count { member: member, category: category-illness })))
      (diversity (unwrap-panic (calculate-excuse-diversity member)))
    )
    (ok {
      total-excuses: total-excuses,
      monday-excuses: monday-excuses,
      credibility: credibility,
      most-used-work: work-usage,
      most-used-illness: illness-usage,
      diversity-score: diversity
    })
  )
)

;; title: excuse-authenticity-validator
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;


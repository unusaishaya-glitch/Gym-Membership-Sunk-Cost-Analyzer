;; Motivation Timeline Reconstructor
;; Maps the decline from 'New Year, New Me' to 'maybe next Monday'

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; Motivation phases
(define-constant phase-initial-enthusiasm "Initial Enthusiasm")
(define-constant phase-honeymoon-decay "Honeymoon Decay")
(define-constant phase-reality-check "Reality Check")
(define-constant phase-abandonment "Abandonment")

;; Data variables
(define-data-var next-member-id uint u1)
(define-data-var next-timeline-id uint u1)

;; Data maps
(define-map member-profiles
  principal
  {
    member-id: uint,
    membership-fee: uint,
    start-date: uint,
    total-visits: uint,
    promised-visits-per-week: uint,
    current-phase: (string-ascii 50),
    enthusiasm-level: uint,
    weeks-active: uint
  }
)

(define-map timeline-records
  { member: principal, timeline-id: uint }
  {
    timestamp: uint,
    enthusiasm-level: uint,
    phase: (string-ascii 50),
    visits-this-week: uint,
    notes: (string-ascii 200)
  }
)

(define-map member-timeline-count
  principal
  uint
)

(define-map weekly-visit-records
  { member: principal, week: uint }
  uint
)

;; Read-only functions

(define-read-only (get-member-profile (member principal))
  (ok (map-get? member-profiles member))
)

(define-read-only (get-timeline-record (member principal) (timeline-id uint))
  (ok (map-get? timeline-records { member: member, timeline-id: timeline-id }))
)

(define-read-only (get-timeline-count (member principal))
  (ok (default-to u0 (map-get? member-timeline-count member)))
)

(define-read-only (calculate-cost-per-visit (member principal))
  (let
    (
      (profile (unwrap! (map-get? member-profiles member) err-not-found))
      (total-visits (get total-visits profile))
      (membership-fee (get membership-fee profile))
      (weeks-active (get weeks-active profile))
    )
    (if (is-eq total-visits u0)
      (ok u0)
      (ok (/ (* membership-fee weeks-active) total-visits))
    )
  )
)

(define-read-only (calculate-shame-coefficient (member principal))
  (let
    (
      (profile (unwrap! (map-get? member-profiles member) err-not-found))
      (promised-weekly (get promised-visits-per-week profile))
      (weeks-active (get weeks-active profile))
      (total-visits (get total-visits profile))
      (expected-visits (* promised-weekly weeks-active))
    )
    (if (is-eq total-visits u0)
      (ok u100)
      (if (>= total-visits expected-visits)
        (ok u0)
        (ok (/ (* (- expected-visits total-visits) u100) expected-visits))
      )
    )
  )
)

(define-read-only (determine-motivation-phase (weeks-active uint) (enthusiasm uint))
  (if (<= weeks-active u2)
    phase-initial-enthusiasm
    (if (<= weeks-active u6)
      phase-honeymoon-decay
      (if (<= weeks-active u12)
        phase-reality-check
        phase-abandonment
      )
    )
  )
)

(define-read-only (get-weekly-visits (member principal) (week uint))
  (ok (default-to u0 (map-get? weekly-visit-records { member: member, week: week })))
)

;; Public functions

(define-public (register-member (membership-fee uint) (promised-visits-per-week uint))
  (let
    (
      (caller tx-sender)
      (member-id (var-get next-member-id))
      (current-time stacks-block-height)
    )
    (asserts! (is-none (map-get? member-profiles caller)) err-already-exists)
    (asserts! (> membership-fee u0) err-invalid-input)
    (asserts! (> promised-visits-per-week u0) err-invalid-input)
    
    (map-set member-profiles caller {
      member-id: member-id,
      membership-fee: membership-fee,
      start-date: current-time,
      total-visits: u0,
      promised-visits-per-week: promised-visits-per-week,
      current-phase: phase-initial-enthusiasm,
      enthusiasm-level: u100,
      weeks-active: u1
    })
    
    (map-set member-timeline-count caller u0)
    (var-set next-member-id (+ member-id u1))
    
    (ok member-id)
  )
)

(define-public (log-gym-visit)
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? member-profiles caller) err-not-found))
      (current-week (get weeks-active profile))
      (current-visits (default-to u0 (map-get? weekly-visit-records { member: caller, week: current-week })))
      (new-total-visits (+ (get total-visits profile) u1))
    )
    ;; Update weekly visits
    (map-set weekly-visit-records 
      { member: caller, week: current-week }
      (+ current-visits u1)
    )
    
    ;; Update member profile
    (map-set member-profiles caller
      (merge profile { total-visits: new-total-visits })
    )
    
    (ok new-total-visits)
  )
)

(define-public (record-timeline-entry (notes (string-ascii 200)))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? member-profiles caller) err-not-found))
      (timeline-count (default-to u0 (map-get? member-timeline-count caller)))
      (new-timeline-id (+ timeline-count u1))
      (current-enthusiasm (get enthusiasm-level profile))
      (current-phase (get current-phase profile))
      (current-week (get weeks-active profile))
      (visits-this-week (default-to u0 (map-get? weekly-visit-records { member: caller, week: current-week })))
    )
    (map-set timeline-records
      { member: caller, timeline-id: new-timeline-id }
      {
        timestamp: stacks-block-height,
        enthusiasm-level: current-enthusiasm,
        phase: current-phase,
        visits-this-week: visits-this-week,
        notes: notes
      }
    )
    
    (map-set member-timeline-count caller new-timeline-id)
    (ok new-timeline-id)
  )
)

(define-public (update-weekly-progress)
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? member-profiles caller) err-not-found))
      (current-week (get weeks-active profile))
      (new-week (+ current-week u1))
      (visits-this-week (default-to u0 (map-get? weekly-visit-records { member: caller, week: current-week })))
      (promised-visits (get promised-visits-per-week profile))
      (current-enthusiasm (get enthusiasm-level profile))
      ;; Calculate enthusiasm decay based on performance
      (performance-ratio (if (is-eq promised-visits u0) u100 (/ (* visits-this-week u100) promised-visits)))
      (new-enthusiasm (if (>= performance-ratio u80)
        (if (< current-enthusiasm u100) (+ current-enthusiasm u5) u100)
        (if (> current-enthusiasm u10) (- current-enthusiasm u10) u5)
      ))
      (new-phase (determine-motivation-phase new-week new-enthusiasm))
    )
    (map-set member-profiles caller
      (merge profile {
        weeks-active: new-week,
        enthusiasm-level: new-enthusiasm,
        current-phase: new-phase
      })
    )
    
    (ok { new-week: new-week, new-enthusiasm: new-enthusiasm, new-phase: new-phase })
  )
)

(define-public (adjust-enthusiasm (adjustment int))
  (let
    (
      (caller tx-sender)
      (profile (unwrap! (map-get? member-profiles caller) err-not-found))
      (current-enthusiasm (get enthusiasm-level profile))
      (new-enthusiasm-int (+ (to-int current-enthusiasm) adjustment))
      (new-enthusiasm (if (< new-enthusiasm-int 0)
        u0
        (if (> new-enthusiasm-int 100)
          u100
          (to-uint new-enthusiasm-int)
        )
      ))
    )
    (map-set member-profiles caller
      (merge profile { enthusiasm-level: new-enthusiasm })
    )
    
    (ok new-enthusiasm)
  )
)

;; title: motivation-timeline-reconstructor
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


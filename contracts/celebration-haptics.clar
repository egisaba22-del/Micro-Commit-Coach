;; celebration-haptics
;; Delivers positive feedback on each micro-commit

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-claimed (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-input (err u204))
(define-constant err-streak-broken (err u205))

;; Celebration types
(define-constant celebration-micro u1)
(define-constant celebration-streak u2)
(define-constant celebration-milestone u3)
(define-constant celebration-perfect-week u4)
(define-constant celebration-champion u5)

;; Milestone thresholds
(define-constant milestone-bronze u10)
(define-constant milestone-silver u25)
(define-constant milestone-gold u50)
(define-constant milestone-platinum u100)
(define-constant milestone-diamond u250)

;; Points system
(define-constant points-per-commit u10)
(define-constant points-streak-bonus u5)
(define-constant points-milestone-multiplier u3)

;; Data Variables
(define-data-var commit-counter uint u0)
(define-data-var celebration-counter uint u0)
(define-data-var total-points-distributed uint u0)

;; Data Maps

;; User stats - comprehensive user progress tracking
(define-map user-stats
  { user: principal }
  {
    total-commits: uint,
    current-streak: uint,
    longest-streak: uint,
    total-points: uint,
    last-commit-height: uint,
    perfect-weeks: uint,
    total-celebrations: uint,
    joined-at: uint
  }
)

;; Commits map - individual commit records
(define-map commits
  { commit-id: uint }
  {
    user: principal,
    timestamp: uint,
    points-earned: uint,
    celebration-triggered: bool,
    streak-at-commit: uint,
    description: (string-utf8 200)
  }
)

;; Celebrations map - celebration events
(define-map celebrations
  { celebration-id: uint }
  {
    user: principal,
    celebration-type: uint,
    triggered-at: uint,
    points-awarded: uint,
    milestone-reached: (optional uint),
    message: (string-utf8 150)
  }
)

;; Milestone tracking
(define-map user-milestones
  { user: principal, milestone: uint }
  { claimed: bool, claimed-at: uint }
)

;; Daily activity tracking
(define-map daily-commits
  { user: principal, day: uint }
  { commit-count: uint }
)

;; User commit index
(define-map user-commits
  { user: principal, commit-id: uint }
  { exists: bool }
)

;; Read-only functions

(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

(define-read-only (get-commit (commit-id uint))
  (map-get? commits { commit-id: commit-id })
)

(define-read-only (get-celebration (celebration-id uint))
  (map-get? celebrations { celebration-id: celebration-id })
)

(define-read-only (get-commit-counter)
  (ok (var-get commit-counter))
)

(define-read-only (get-celebration-counter)
  (ok (var-get celebration-counter))
)

(define-read-only (get-total-points-distributed)
  (ok (var-get total-points-distributed))
)

(define-read-only (has-claimed-milestone (user principal) (milestone uint))
  (match (map-get? user-milestones { user: user, milestone: milestone })
    milestone-data (ok (get claimed milestone-data))
    (ok false)
  )
)

(define-read-only (calculate-streak-bonus (streak uint))
  (ok (* streak points-streak-bonus))
)

(define-read-only (get-next-milestone (user principal))
  (match (map-get? user-stats { user: user })
    stats
      (let
        ((total-user-commits (get total-commits stats)))
        (if (< total-user-commits milestone-bronze)
          (ok milestone-bronze)
          (if (< total-user-commits milestone-silver)
            (ok milestone-silver)
            (if (< total-user-commits milestone-gold)
              (ok milestone-gold)
              (if (< total-user-commits milestone-platinum)
                (ok milestone-platinum)
                (ok milestone-diamond)
              )
            )
          )
        )
      )
    (ok milestone-bronze)
  )
)

(define-read-only (get-user-rank (user principal))
  (match (map-get? user-stats { user: user })
    stats
      (let
        ((total-user-commits (get total-commits stats)))
        (if (>= total-user-commits milestone-diamond)
          (ok "Diamond Champion")
          (if (>= total-user-commits milestone-platinum)
            (ok "Platinum Master")
            (if (>= total-user-commits milestone-gold)
              (ok "Gold Achiever")
              (if (>= total-user-commits milestone-silver)
                (ok "Silver Performer")
                (if (>= total-user-commits milestone-bronze)
                  (ok "Bronze Starter")
                  (ok "Beginner")
                )
              )
            )
          )
        )
      )
    (ok "Unranked")
  )
)

;; Private helper functions

(define-private (initialize-user-stats (user principal))
  (map-set user-stats
    { user: user }
    {
      total-commits: u0,
      current-streak: u0,
      longest-streak: u0,
      total-points: u0,
      last-commit-height: u0,
      perfect-weeks: u0,
      total-celebrations: u0,
      joined-at: burn-block-height
    }
  )
)

(define-private (check-and-update-streak (user principal) (current-height uint))
  (match (map-get? user-stats { user: user })
    stats
      (let
        (
          (last-height (get last-commit-height stats))
          (current-streak (get current-streak stats))
          (blocks-diff (- current-height last-height))
        )
        (if (is-eq last-height u0)
          u1
          (if (<= blocks-diff u288) ;; ~2 days tolerance
            (+ current-streak u1)
            u1 ;; streak broken, reset to 1
          )
        )
      )
    u1
  )
)

;; Public functions

(define-public (record-commit (description (string-utf8 200)))
  (let
    (
      (new-commit-id (+ (var-get commit-counter) u1))
      (current-height burn-block-height)
      (stats (default-to
        {
          total-commits: u0,
          current-streak: u0,
          longest-streak: u0,
          total-points: u0,
          last-commit-height: u0,
          perfect-weeks: u0,
          total-celebrations: u0,
          joined-at: current-height
        }
        (map-get? user-stats { user: tx-sender })
      ))
      (new-streak (check-and-update-streak tx-sender current-height))
      (streak-bonus (* new-streak points-streak-bonus))
      (total-points (+ points-per-commit streak-bonus))
      (new-total-commits (+ (get total-commits stats) u1))
      (new-longest-streak (if (> new-streak (get longest-streak stats))
        new-streak
        (get longest-streak stats)
      ))
    )
    ;; Initialize user if new
    (if (is-eq (get total-commits stats) u0)
      (initialize-user-stats tx-sender)
      true
    )
    
    ;; Record the commit
    (map-set commits
      { commit-id: new-commit-id }
      {
        user: tx-sender,
        timestamp: current-height,
        points-earned: total-points,
        celebration-triggered: true,
        streak-at-commit: new-streak,
        description: description
      }
    )
    
    ;; Update user stats
    (map-set user-stats
      { user: tx-sender }
      (merge stats {
        total-commits: new-total-commits,
        current-streak: new-streak,
        longest-streak: new-longest-streak,
        total-points: (+ (get total-points stats) total-points),
        last-commit-height: current-height
      })
    )
    
    ;; Index commit
    (map-set user-commits
      { user: tx-sender, commit-id: new-commit-id }
      { exists: true }
    )
    
    ;; Update counters
    (var-set commit-counter new-commit-id)
    (var-set total-points-distributed (+ (var-get total-points-distributed) total-points))
    
    (ok { commit-id: new-commit-id, points: total-points, streak: new-streak })
  )
)

(define-public (trigger-celebration (celebration-type uint) (message (string-utf8 150)))
  (let
    (
      (new-celebration-id (+ (var-get celebration-counter) u1))
      (stats (unwrap! (map-get? user-stats { user: tx-sender }) err-not-found))
      (milestone (if (is-eq celebration-type celebration-milestone)
        (some (get total-commits stats))
        none
      ))
      (bonus-points (* (get current-streak stats) points-milestone-multiplier))
    )
    (map-set celebrations
      { celebration-id: new-celebration-id }
      {
        user: tx-sender,
        celebration-type: celebration-type,
        triggered-at: burn-block-height,
        points-awarded: bonus-points,
        milestone-reached: milestone,
        message: message
      }
    )
    
    (map-set user-stats
      { user: tx-sender }
      (merge stats {
        total-celebrations: (+ (get total-celebrations stats) u1),
        total-points: (+ (get total-points stats) bonus-points)
      })
    )
    
    (var-set celebration-counter new-celebration-id)
    (ok new-celebration-id)
  )
)

(define-public (claim-milestone (milestone uint))
  (let
    (
      (stats (unwrap! (map-get? user-stats { user: tx-sender }) err-not-found))
      (already-claimed 
        (match (map-get? user-milestones { user: tx-sender, milestone: milestone })
          data (get claimed data)
          false
        )
      )
    )
    (asserts! (not already-claimed) err-already-claimed)
    (asserts! (>= (get total-commits stats) milestone) err-unauthorized)
    
    (map-set user-milestones
      { user: tx-sender, milestone: milestone }
      { claimed: true, claimed-at: burn-block-height }
    )
    
    (let
      ((milestone-points (* milestone points-milestone-multiplier)))
      (map-set user-stats
        { user: tx-sender }
        (merge stats { total-points: (+ (get total-points stats) milestone-points) })
      )
      (ok milestone-points)
    )
  )
)

;; title: celebration-haptics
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


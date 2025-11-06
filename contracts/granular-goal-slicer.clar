;; granular-goal-slicer
;; Auto-splits big tasks into chunks that can be completed in under 15 minutes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-task-limit (err u105))
(define-constant err-invalid-status (err u106))

;; Task status constants
(define-constant status-pending u0)
(define-constant status-in-progress u1)
(define-constant status-completed u2)
(define-constant status-archived u3)

;; Configuration constants
(define-constant max-tasks-per-goal u50)
(define-constant max-description-length u500)
(define-constant min-task-duration u5) ;; minimum 5 minutes
(define-constant max-task-duration u15) ;; maximum 15 minutes

;; Data Variables
(define-data-var goal-counter uint u0)
(define-data-var task-counter uint u0)

;; Data Maps

;; Goals map - stores high-level goals
(define-map goals
  { goal-id: uint }
  {
    owner: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    target-completion: uint,
    created-at: uint,
    total-tasks: uint,
    completed-tasks: uint,
    is-active: bool
  }
)

;; Tasks map - stores individual micro-tasks
(define-map tasks
  { task-id: uint }
  {
    goal-id: uint,
    owner: principal,
    title: (string-ascii 100),
    description: (string-utf8 300),
    estimated-minutes: uint,
    status: uint,
    created-at: uint,
    completed-at: (optional uint),
    order-index: uint
  }
)

;; User goals mapping - tracks goals per user
(define-map user-goals
  { user: principal, goal-id: uint }
  { exists: bool }
)

;; Goal tasks index - tracks tasks for each goal
(define-map goal-tasks
  { goal-id: uint, task-id: uint }
  { exists: bool }
)

;; Read-only functions

(define-read-only (get-goal (goal-id uint))
  (map-get? goals { goal-id: goal-id })
)

(define-read-only (get-task (task-id uint))
  (map-get? tasks { task-id: task-id })
)

(define-read-only (get-goal-counter)
  (ok (var-get goal-counter))
)

(define-read-only (get-task-counter)
  (ok (var-get task-counter))
)

(define-read-only (is-goal-owner (goal-id uint) (user principal))
  (match (map-get? goals { goal-id: goal-id })
    goal-data (ok (is-eq (get owner goal-data) user))
    (err err-not-found)
  )
)

(define-read-only (is-task-owner (task-id uint) (user principal))
  (match (map-get? tasks { task-id: task-id })
    task-data (ok (is-eq (get owner task-data) user))
    (err err-not-found)
  )
)

(define-read-only (get-goal-progress (goal-id uint))
  (match (map-get? goals { goal-id: goal-id })
    goal-data
      (let
        (
          (total (get total-tasks goal-data))
          (completed (get completed-tasks goal-data))
        )
        (if (is-eq total u0)
          (ok u0)
          (ok (/ (* completed u100) total))
        )
      )
    (err err-not-found)
  )
)

;; Public functions

(define-public (create-goal (title (string-ascii 100)) (description (string-utf8 500)) (target-days uint))
  (let
    (
      (new-goal-id (+ (var-get goal-counter) u1))
      (current-time burn-block-height)
      (target-completion (+ current-time (* target-days u144))) ;; ~144 blocks per day
    )
    (asserts! (> target-days u0) err-invalid-input)
    (map-set goals
      { goal-id: new-goal-id }
      {
        owner: tx-sender,
        title: title,
        description: description,
        target-completion: target-completion,
        created-at: current-time,
        total-tasks: u0,
        completed-tasks: u0,
        is-active: true
      }
    )
    (map-set user-goals
      { user: tx-sender, goal-id: new-goal-id }
      { exists: true }
    )
    (var-set goal-counter new-goal-id)
    (ok new-goal-id)
  )
)

(define-public (create-task 
    (goal-id uint) 
    (title (string-ascii 100)) 
    (description (string-utf8 300)) 
    (estimated-minutes uint)
  )
  (let
    (
      (goal-data (unwrap! (map-get? goals { goal-id: goal-id }) err-not-found))
      (new-task-id (+ (var-get task-counter) u1))
      (current-time burn-block-height)
      (current-total (get total-tasks goal-data))
    )
    (asserts! (is-eq (get owner goal-data) tx-sender) err-unauthorized)
    (asserts! (get is-active goal-data) err-invalid-status)
    (asserts! (< current-total max-tasks-per-goal) err-task-limit)
    (asserts! (>= estimated-minutes min-task-duration) err-invalid-input)
    (asserts! (<= estimated-minutes max-task-duration) err-invalid-input)
    
    (map-set tasks
      { task-id: new-task-id }
      {
        goal-id: goal-id,
        owner: tx-sender,
        title: title,
        description: description,
        estimated-minutes: estimated-minutes,
        status: status-pending,
        created-at: current-time,
        completed-at: none,
        order-index: current-total
      }
    )
    
    (map-set goal-tasks
      { goal-id: goal-id, task-id: new-task-id }
      { exists: true }
    )
    
    (map-set goals
      { goal-id: goal-id }
      (merge goal-data { total-tasks: (+ current-total u1) })
    )
    
    (var-set task-counter new-task-id)
    (ok new-task-id)
  )
)

(define-public (update-task-status (task-id uint) (new-status uint))
  (let
    (
      (task-data (unwrap! (map-get? tasks { task-id: task-id }) err-not-found))
      (goal-id (get goal-id task-data))
      (goal-data (unwrap! (map-get? goals { goal-id: goal-id }) err-not-found))
    )
    (asserts! (is-eq (get owner task-data) tx-sender) err-unauthorized)
    (asserts! (<= new-status status-archived) err-invalid-status)
    
    (if (and (is-eq new-status status-completed) (not (is-eq (get status task-data) status-completed)))
      (begin
        (map-set tasks
          { task-id: task-id }
          (merge task-data { 
            status: new-status,
            completed-at: (some burn-block-height)
          })
        )
        (map-set goals
          { goal-id: goal-id }
          (merge goal-data { 
            completed-tasks: (+ (get completed-tasks goal-data) u1)
          })
        )
        (ok true)
      )
      (begin
        (map-set tasks
          { task-id: task-id }
          (merge task-data { status: new-status })
        )
        (ok true)
      )
    )
  )
)

(define-public (archive-goal (goal-id uint))
  (let
    (
      (goal-data (unwrap! (map-get? goals { goal-id: goal-id }) err-not-found))
    )
    (asserts! (is-eq (get owner goal-data) tx-sender) err-unauthorized)
    (map-set goals
      { goal-id: goal-id }
      (merge goal-data { is-active: false })
    )
    (ok true)
  )
)

(define-public (reactivate-goal (goal-id uint))
  (let
    (
      (goal-data (unwrap! (map-get? goals { goal-id: goal-id }) err-not-found))
    )
    (asserts! (is-eq (get owner goal-data) tx-sender) err-unauthorized)
    (map-set goals
      { goal-id: goal-id }
      (merge goal-data { is-active: true })
    )
    (ok true)
  )
)

(define-public (start-task (task-id uint))
  (let
    (
      (task-data (unwrap! (map-get? tasks { task-id: task-id }) err-not-found))
    )
    (asserts! (is-eq (get owner task-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status task-data) status-pending) err-invalid-status)
    (map-set tasks
      { task-id: task-id }
      (merge task-data { status: status-in-progress })
    )
    (ok true)
  )
)

;; title: granular-goal-slicer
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


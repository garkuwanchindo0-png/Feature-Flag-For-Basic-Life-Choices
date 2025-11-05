;; breakfast-experimentation-platform
;; A/B tests cereal vs cereal with statistically insignificant outcomes
;; Feature flag management for breakfast decision-making

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-percentage (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-flag-disabled (err u105))
(define-constant err-invalid-variant (err u106))

;; Data Variables
(define-data-var flag-counter uint u0)
(define-data-var experiment-counter uint u0)

;; Data Maps

;; Feature flag storage
(define-map feature-flags
  { flag-id: uint }
  {
    name: (string-ascii 64),
    description: (string-utf8 256),
    owner: principal,
    enabled: bool,
    rollout-percentage: uint,
    created-at: uint,
    updated-at: uint
  }
)

;; User-specific flag assignments
(define-map user-flags
  { user: principal, flag-id: uint }
  {
    variant: (string-ascii 32),
    enrolled-at: uint,
    active: bool
  }
)

;; Experiment results tracking
(define-map experiment-results
  { experiment-id: uint }
  {
    flag-id: uint,
    control-group-size: uint,
    treatment-group-size: uint,
    control-conversions: uint,
    treatment-conversions: uint,
    statistical-significance: uint,
    conclusion: (string-utf8 256)
  }
)

;; Flag name to ID mapping
(define-map flag-names
  { name: (string-ascii 64) }
  { flag-id: uint }
)

;; Read-only functions

(define-read-only (get-flag (flag-id uint))
  (map-get? feature-flags { flag-id: flag-id })
)

(define-read-only (get-flag-by-name (name (string-ascii 64)))
  (match (map-get? flag-names { name: name })
    flag-info (get-flag (get flag-id flag-info))
    none
  )
)

(define-read-only (get-user-flag (user principal) (flag-id uint))
  (map-get? user-flags { user: user, flag-id: flag-id })
)

(define-read-only (get-experiment-result (experiment-id uint))
  (map-get? experiment-results { experiment-id: experiment-id })
)

(define-read-only (get-flag-counter)
  (ok (var-get flag-counter))
)

(define-read-only (get-experiment-counter)
  (ok (var-get experiment-counter))
)

(define-read-only (is-flag-enabled-for-user (user principal) (flag-id uint))
  (match (get-user-flag user flag-id)
    user-flag-data (ok (get active user-flag-data))
    (ok false)
  )
)

;; Public functions

;; Create a new feature flag
(define-public (create-flag (name (string-ascii 64)) (description (string-utf8 256)) (rollout-percentage uint))
  (let
    (
      (new-flag-id (+ (var-get flag-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= rollout-percentage u100) err-invalid-percentage)
    (asserts! (is-none (map-get? flag-names { name: name })) err-already-exists)
    
    (map-set feature-flags
      { flag-id: new-flag-id }
      {
        name: name,
        description: description,
        owner: tx-sender,
        enabled: true,
        rollout-percentage: rollout-percentage,
        created-at: stacks-block-height,
        updated-at: stacks-block-height
      }
    )
    
    (map-set flag-names
      { name: name }
      { flag-id: new-flag-id }
    )
    
    (var-set flag-counter new-flag-id)
    (ok new-flag-id)
  )
)

;; Update flag rollout percentage
(define-public (update-rollout (flag-id uint) (new-percentage uint))
  (let
    (
      (flag (unwrap! (get-flag flag-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner flag)) err-unauthorized)
    (asserts! (<= new-percentage u100) err-invalid-percentage)
    
    (map-set feature-flags
      { flag-id: flag-id }
      (merge flag { rollout-percentage: new-percentage, updated-at: stacks-block-height })
    )
    (ok true)
  )
)

;; Enable or disable a flag
(define-public (toggle-flag (flag-id uint) (enabled bool))
  (let
    (
      (flag (unwrap! (get-flag flag-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner flag)) err-unauthorized)
    
    (map-set feature-flags
      { flag-id: flag-id }
      (merge flag { enabled: enabled, updated-at: stacks-block-height })
    )
    (ok true)
  )
)

;; Enroll a user in a flag experiment
(define-public (enroll-user (user principal) (flag-id uint) (variant (string-ascii 32)))
  (let
    (
      (flag (unwrap! (get-flag flag-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner flag)) err-unauthorized)
    (asserts! (get enabled flag) err-flag-disabled)
    
    (map-set user-flags
      { user: user, flag-id: flag-id }
      {
        variant: variant,
        enrolled-at: stacks-block-height,
        active: true
      }
    )
    (ok true)
  )
)

;; Remove user from flag experiment
(define-public (unenroll-user (user principal) (flag-id uint))
  (let
    (
      (flag (unwrap! (get-flag flag-id) err-not-found))
      (user-flag (unwrap! (get-user-flag user flag-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner flag)) err-unauthorized)
    
    (map-set user-flags
      { user: user, flag-id: flag-id }
      (merge user-flag { active: false })
    )
    (ok true)
  )
)

;; Record experiment results
(define-public (record-experiment-result 
    (flag-id uint)
    (control-size uint)
    (treatment-size uint)
    (control-conv uint)
    (treatment-conv uint)
    (significance uint)
    (conclusion (string-utf8 256))
  )
  (let
    (
      (flag (unwrap! (get-flag flag-id) err-not-found))
      (new-experiment-id (+ (var-get experiment-counter) u1))
    )
    (asserts! (is-eq tx-sender (get owner flag)) err-unauthorized)
    
    (map-set experiment-results
      { experiment-id: new-experiment-id }
      {
        flag-id: flag-id,
        control-group-size: control-size,
        treatment-group-size: treatment-size,
        control-conversions: control-conv,
        treatment-conversions: treatment-conv,
        statistical-significance: significance,
        conclusion: conclusion
      }
    )
    
    (var-set experiment-counter new-experiment-id)
    (ok new-experiment-id)
  )
)

;; Batch enroll users
(define-public (batch-enroll-users (flag-id uint) (variant (string-ascii 32)) (users (list 10 principal)))
  (let
    (
      (flag (unwrap! (get-flag flag-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner flag)) err-unauthorized)
    (asserts! (get enabled flag) err-flag-disabled)
    
    (ok (map enroll-user-helper users))
  )
)

;; Helper function for batch enrollment
(define-private (enroll-user-helper (user principal))
  user
)

;; Update flag description
(define-public (update-description (flag-id uint) (new-description (string-utf8 256)))
  (let
    (
      (flag (unwrap! (get-flag flag-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner flag)) err-unauthorized)
    
    (map-set feature-flags
      { flag-id: flag-id }
      (merge flag { description: new-description, updated-at: stacks-block-height })
    )
    (ok true)
  )
)


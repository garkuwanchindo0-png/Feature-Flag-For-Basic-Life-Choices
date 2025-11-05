;; laundry-rollout-controller
;; Canary-deploys one sock at a time to the dryer
;; Progressive rollout management for laundry operations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-percentage (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-deployment-failed (err u205))
(define-constant err-max-capacity (err u206))
(define-constant err-unhealthy-deployment (err u207))
(define-constant err-sock-missing (err u208))

;; Deployment stages
(define-constant stage-initial u1)
(define-constant stage-canary u2)
(define-constant stage-progressive u3)
(define-constant stage-full u4)
(define-constant stage-rollback u5)

;; Data Variables
(define-data-var deployment-counter uint u0)
(define-data-var sock-counter uint u0)
(define-data-var total-capacity uint u100)
(define-data-var current-load uint u0)

;; Data Maps

;; Sock inventory management
(define-map sock-inventory
  { sock-id: uint }
  {
    name: (string-ascii 64),
    color: (string-ascii 32),
    owner: principal,
    status: (string-ascii 32),
    pair-id: (optional uint),
    location: (string-ascii 32),
    health-score: uint,
    deployed-at: (optional uint)
  }
)

;; Deployment tracking
(define-map deployments
  { deployment-id: uint }
  {
    name: (string-ascii 64),
    stage: uint,
    rollout-percentage: uint,
    socks-deployed: uint,
    socks-healthy: uint,
    socks-missing: uint,
    started-at: uint,
    updated-at: uint,
    owner: principal,
    auto-rollback: bool
  }
)

;; Sock to deployment mapping
(define-map sock-deployments
  { sock-id: uint }
  { deployment-id: uint }
)

;; Health check records
(define-map health-checks
  { sock-id: uint, check-time: uint }
  {
    fabric-integrity: uint,
    color-retention: uint,
    elasticity: uint,
    overall-health: uint
  }
)

;; Deployment name to ID mapping
(define-map deployment-names
  { name: (string-ascii 64) }
  { deployment-id: uint }
)

;; Read-only functions

(define-read-only (get-sock (sock-id uint))
  (map-get? sock-inventory { sock-id: sock-id })
)

(define-read-only (get-deployment (deployment-id uint))
  (map-get? deployments { deployment-id: deployment-id })
)

(define-read-only (get-deployment-by-name (name (string-ascii 64)))
  (match (map-get? deployment-names { name: name })
    deployment-info (get-deployment (get deployment-id deployment-info))
    none
  )
)

(define-read-only (get-sock-deployment (sock-id uint))
  (map-get? sock-deployments { sock-id: sock-id })
)

(define-read-only (get-health-check (sock-id uint) (check-time uint))
  (map-get? health-checks { sock-id: sock-id, check-time: check-time })
)

(define-read-only (get-current-capacity)
  (ok {
    total: (var-get total-capacity),
    used: (var-get current-load),
    available: (- (var-get total-capacity) (var-get current-load))
  })
)

(define-read-only (get-sock-counter)
  (ok (var-get sock-counter))
)

(define-read-only (get-deployment-counter)
  (ok (var-get deployment-counter))
)

;; Public functions

;; Register a new sock
(define-public (register-sock (name (string-ascii 64)) (color (string-ascii 32)) (pair-id (optional uint)))
  (let
    (
      (new-sock-id (+ (var-get sock-counter) u1))
    )
    (map-set sock-inventory
      { sock-id: new-sock-id }
      {
        name: name,
        color: color,
        owner: tx-sender,
        status: "ready",
        pair-id: pair-id,
        location: "drawer",
        health-score: u100,
        deployed-at: none
      }
    )
    
    (var-set sock-counter new-sock-id)
    (ok new-sock-id)
  )
)

;; Create a new deployment
(define-public (create-deployment (name (string-ascii 64)) (initial-percentage uint) (auto-rollback bool))
  (let
    (
      (new-deployment-id (+ (var-get deployment-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= initial-percentage u100) err-invalid-percentage)
    (asserts! (is-none (map-get? deployment-names { name: name })) err-already-exists)
    
    (map-set deployments
      { deployment-id: new-deployment-id }
      {
        name: name,
        stage: stage-initial,
        rollout-percentage: initial-percentage,
        socks-deployed: u0,
        socks-healthy: u0,
        socks-missing: u0,
        started-at: stacks-block-height,
        updated-at: stacks-block-height,
        owner: tx-sender,
        auto-rollback: auto-rollback
      }
    )
    
    (map-set deployment-names
      { name: name }
      { deployment-id: new-deployment-id }
    )
    
    (var-set deployment-counter new-deployment-id)
    (ok new-deployment-id)
  )
)

;; Deploy a sock to dryer
(define-public (deploy-sock (sock-id uint) (deployment-id uint))
  (let
    (
      (sock (unwrap! (get-sock sock-id) err-not-found))
      (deployment (unwrap! (get-deployment deployment-id) err-not-found))
      (available-capacity (- (var-get total-capacity) (var-get current-load)))
    )
    (asserts! (is-eq tx-sender (get owner deployment)) err-unauthorized)
    (asserts! (> available-capacity u0) err-max-capacity)
    (asserts! (is-eq (get status sock) "ready") err-deployment-failed)
    
    ;; Update sock status
    (map-set sock-inventory
      { sock-id: sock-id }
      (merge sock {
        status: "deployed",
        location: "dryer",
        deployed-at: (some stacks-block-height)
      })
    )
    
    ;; Link sock to deployment
    (map-set sock-deployments
      { sock-id: sock-id }
      { deployment-id: deployment-id }
    )
    
    ;; Update deployment stats
    (map-set deployments
      { deployment-id: deployment-id }
      (merge deployment {
        socks-deployed: (+ (get socks-deployed deployment) u1),
        socks-healthy: (+ (get socks-healthy deployment) u1),
        updated-at: stacks-block-height
      })
    )
    
    ;; Update capacity
    (var-set current-load (+ (var-get current-load) u1))
    (ok true)
  )
)

;; Perform health check on deployed sock
(define-public (health-check-sock (sock-id uint) (fabric uint) (color-ret uint) (elastic uint))
  (let
    (
      (sock (unwrap! (get-sock sock-id) err-not-found))
      (overall (/ (+ fabric (+ color-ret elastic)) u3))
    )
    (asserts! (is-eq (get status sock) "deployed") err-deployment-failed)
    
    (map-set health-checks
      { sock-id: sock-id, check-time: stacks-block-height }
      {
        fabric-integrity: fabric,
        color-retention: color-ret,
        elasticity: elastic,
        overall-health: overall
      }
    )
    
    ;; Update sock health score
    (map-set sock-inventory
      { sock-id: sock-id }
      (merge sock { health-score: overall })
    )
    
    (ok overall)
  )
)

;; Progress deployment to next stage
(define-public (progress-deployment (deployment-id uint) (new-percentage uint))
  (let
    (
      (deployment (unwrap! (get-deployment deployment-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner deployment)) err-unauthorized)
    (asserts! (<= new-percentage u100) err-invalid-percentage)
    (asserts! (>= new-percentage (get rollout-percentage deployment)) err-invalid-percentage)
    
    (map-set deployments
      { deployment-id: deployment-id }
      (merge deployment {
        stage: (+ (get stage deployment) u1),
        rollout-percentage: new-percentage,
        updated-at: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Rollback deployment
(define-public (rollback-deployment (deployment-id uint))
  (let
    (
      (deployment (unwrap! (get-deployment deployment-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner deployment)) err-unauthorized)
    
    (map-set deployments
      { deployment-id: deployment-id }
      (merge deployment {
        stage: stage-rollback,
        updated-at: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Report missing sock
(define-public (report-missing-sock (sock-id uint))
  (let
    (
      (sock (unwrap! (get-sock sock-id) err-not-found))
      (sock-deploy (unwrap! (get-sock-deployment sock-id) err-not-found))
      (deployment (unwrap! (get-deployment (get deployment-id sock-deploy)) err-not-found))
    )
    (asserts! (is-eq (get status sock) "deployed") err-sock-missing)
    
    ;; Update sock status
    (map-set sock-inventory
      { sock-id: sock-id }
      (merge sock {
        status: "missing",
        location: "unknown"
      })
    )
    
    ;; Update deployment stats
    (map-set deployments
      { deployment-id: (get deployment-id sock-deploy) }
      (merge deployment {
        socks-missing: (+ (get socks-missing deployment) u1),
        socks-healthy: (- (get socks-healthy deployment) u1),
        updated-at: stacks-block-height
      })
    )
    
    ;; Decrease load
    (var-set current-load (- (var-get current-load) u1))
    (ok true)
  )
)

;; Complete sock cycle and return to drawer
(define-public (complete-cycle (sock-id uint))
  (let
    (
      (sock (unwrap! (get-sock sock-id) err-not-found))
    )
    (asserts! (is-eq (get status sock) "deployed") err-deployment-failed)
    
    (map-set sock-inventory
      { sock-id: sock-id }
      (merge sock {
        status: "ready",
        location: "drawer",
        deployed-at: none
      })
    )
    
    ;; Decrease load
    (var-set current-load (- (var-get current-load) u1))
    (ok true)
  )
)

;; Update total capacity
(define-public (set-capacity (new-capacity uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= new-capacity (var-get current-load)) err-max-capacity)
    (var-set total-capacity new-capacity)
    (ok true)
  )
)


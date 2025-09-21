;; AidChain Distribution Tracker Contract
;; Handles aid package distribution, delivery confirmation, and real-time tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-status (err u204))
(define-constant err-invalid-delivery (err u205))
(define-constant err-invalid-package (err u206))

;; Data Variables
(define-data-var next-distribution-id uint u1)
(define-data-var next-event-id uint u1)
(define-data-var total-distributions uint u0)
(define-data-var total-deliveries-confirmed uint u0)

;; Data Maps
(define-map distributions
  { distribution-id: uint }
  {
    package-id: uint,
    beneficiary-id: uint,
    distributor: principal,
    delivery-location: (string-ascii 200),
    status: (string-ascii 20),
    created-at: uint,
    delivered-at: (optional uint),
    confirmed-by: (optional principal)
  }
)

(define-map distribution-events
  { event-id: uint }
  {
    distribution-id: uint,
    event-type: (string-ascii 30),
    description: (string-ascii 300),
    timestamp: uint,
    actor: principal,
    location: (optional (string-ascii 200))
  }
)

(define-map authorized-distributors
  { distributor: principal }
  { authorized: bool, region: (string-ascii 100) }
)

(define-map delivery-confirmations
  { distribution-id: uint }
  {
    confirmed-by: principal,
    confirmation-method: (string-ascii 50),
    notes: (string-ascii 500),
    timestamp: uint,
    photo-hash: (optional (string-ascii 64))
  }
)

;; Authorization Functions
(define-private (is-contract-owner (user principal))
  (is-eq user contract-owner)
)

(define-private (is-authorized-distributor (user principal))
  (default-to false (get authorized (map-get? authorized-distributors { distributor: user })))
)

(define-private (is-authorized-user (user principal))
  (or (is-contract-owner user) (is-authorized-distributor user))
)

;; Admin Functions
(define-public (add-distributor (distributor principal) (region (string-ascii 100)))
  (begin
    (asserts! (is-contract-owner tx-sender) err-owner-only)
    (ok (map-set authorized-distributors
      { distributor: distributor }
      { authorized: true, region: region }
    ))
  )
)

(define-public (remove-distributor (distributor principal))
  (begin
    (asserts! (is-contract-owner tx-sender) err-owner-only)
    (ok (map-set authorized-distributors
      { distributor: distributor }
      { authorized: false, region: "" }
    ))
  )
)

;; Distribution Management Functions
(define-public (create-distribution (package-id uint) (beneficiary-id uint) (delivery-location (string-ascii 200)))
  (let (
    (distribution-id (var-get next-distribution-id))
    (current-timestamp u1)
  )
    (asserts! (is-authorized-distributor tx-sender) err-unauthorized)
    
    (map-set distributions
      { distribution-id: distribution-id }
      {
        package-id: package-id,
        beneficiary-id: beneficiary-id,
        distributor: tx-sender,
        delivery-location: delivery-location,
        status: "initiated",
        created-at: current-timestamp,
        delivered-at: none,
        confirmed-by: none
      }
    )
    
    (var-set next-distribution-id (+ distribution-id u1))
    (var-set total-distributions (+ (var-get total-distributions) u1))
    
    (unwrap-panic (log-distribution-event
      distribution-id
      "distribution_created"
      "Distribution initiated for aid package"
      (some delivery-location)
    ))
    
    (ok distribution-id)
  )
)

(define-public (update-distribution-status (distribution-id uint) (new-status (string-ascii 20)) (notes (string-ascii 300)))
  (let (
    (distribution-data (unwrap! (map-get? distributions { distribution-id: distribution-id }) err-not-found))
    (current-timestamp u1)
  )
    (asserts! (is-eq (get distributor distribution-data) tx-sender) err-unauthorized)
    
    (map-set distributions
      { distribution-id: distribution-id }
      (merge distribution-data { status: new-status })
    )
    
    (unwrap-panic (log-distribution-event
      distribution-id
      "status_updated"
      notes
      none
    ))
    
    (ok true)
  )
)

(define-public (mark-as-delivered (distribution-id uint) (delivery-location (string-ascii 200)))
  (let (
    (distribution-data (unwrap! (map-get? distributions { distribution-id: distribution-id }) err-not-found))
    (current-timestamp u1)
  )
    (asserts! (is-eq (get distributor distribution-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status distribution-data) "in_transit") err-invalid-status)
    
    (map-set distributions
      { distribution-id: distribution-id }
      (merge distribution-data {
        status: "delivered",
        delivered-at: (some current-timestamp)
      })
    )
    
    (unwrap-panic (log-distribution-event
      distribution-id
      "delivered"
      "Aid package delivered to beneficiary"
      (some delivery-location)
    ))
    
    (ok true)
  )
)

;; Delivery Confirmation Functions
(define-public (confirm-delivery (distribution-id uint) (confirmation-method (string-ascii 50)) (notes (string-ascii 500)) (photo-hash (optional (string-ascii 64))))
  (let (
    (distribution-data (unwrap! (map-get? distributions { distribution-id: distribution-id }) err-not-found))
    (current-timestamp u1)
  )
    (asserts! (is-eq (get status distribution-data) "delivered") err-invalid-delivery)
    
    (map-set delivery-confirmations
      { distribution-id: distribution-id }
      {
        confirmed-by: tx-sender,
        confirmation-method: confirmation-method,
        notes: notes,
        timestamp: current-timestamp,
        photo-hash: photo-hash
      }
    )
    
    (map-set distributions
      { distribution-id: distribution-id }
      (merge distribution-data {
        status: "confirmed",
        confirmed-by: (some tx-sender)
      })
    )
    
    (var-set total-deliveries-confirmed (+ (var-get total-deliveries-confirmed) u1))
    
    (unwrap-panic (log-distribution-event
      distribution-id
      "delivery_confirmed"
      "Delivery confirmed by beneficiary or witness"
      none
    ))
    
    (ok true)
  )
)

;; Event Logging Functions
(define-public (log-distribution-event (distribution-id uint) (event-type (string-ascii 30)) (description (string-ascii 300)) (location (optional (string-ascii 200))))
  (let (
    (event-id (var-get next-event-id))
    (current-timestamp u1)
  )
    (map-set distribution-events
      { event-id: event-id }
      {
        distribution-id: distribution-id,
        event-type: event-type,
        description: description,
        timestamp: current-timestamp,
        actor: tx-sender,
        location: location
      }
    )
    
    (var-set next-event-id (+ event-id u1))
    
    (ok event-id)
  )
)

;; Tracking Functions
(define-public (start-transit (distribution-id uint) (estimated-arrival (string-ascii 100)))
  (let (
    (distribution-data (unwrap! (map-get? distributions { distribution-id: distribution-id }) err-not-found))
  )
    (asserts! (is-eq (get distributor distribution-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status distribution-data) "initiated") err-invalid-status)
    
    (map-set distributions
      { distribution-id: distribution-id }
      (merge distribution-data { status: "in_transit" })
    )
    
    (unwrap-panic (log-distribution-event
      distribution-id
      "in_transit"
      (concat "Aid package in transit. ETA: " estimated-arrival)
      none
    ))
    
    (ok true)
  )
)

;; Read-only Functions
(define-read-only (get-distribution (distribution-id uint))
  (map-get? distributions { distribution-id: distribution-id })
)

(define-read-only (get-distribution-event (event-id uint))
  (map-get? distribution-events { event-id: event-id })
)

(define-read-only (get-delivery-confirmation (distribution-id uint))
  (map-get? delivery-confirmations { distribution-id: distribution-id })
)

(define-read-only (get-distributor-status (distributor principal))
  (default-to { authorized: false, region: "" } (map-get? authorized-distributors { distributor: distributor }))
)

(define-read-only (get-distribution-stats)
  {
    total-distributions: (var-get total-distributions),
    total-deliveries-confirmed: (var-get total-deliveries-confirmed),
    next-distribution-id: (var-get next-distribution-id),
    next-event-id: (var-get next-event-id)
  }
)

(define-read-only (get-distribution-timeline (distribution-id uint))
  {
    distribution: (map-get? distributions { distribution-id: distribution-id }),
    confirmation: (map-get? delivery-confirmations { distribution-id: distribution-id })
  }
)

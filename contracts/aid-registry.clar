;; AidChain Aid Registry Contract
;; Manages donations, aid packages, and beneficiary registry for NGO aid distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-status (err u106))

;; Data Variables
(define-data-var next-donation-id uint u1)
(define-data-var next-package-id uint u1)
(define-data-var next-beneficiary-id uint u1)
(define-data-var total-donations-received uint u0)
(define-data-var total-aid-distributed uint u0)

;; Data Maps
(define-map donations
  { donation-id: uint }
  {
    donor: principal,
    amount: uint,
    purpose: (string-ascii 100),
    timestamp: uint,
    allocated: bool
  }
)

(define-map aid-packages
  { package-id: uint }
  {
    amount: uint,
    description: (string-ascii 200),
    beneficiary-id: (optional uint),
    status: (string-ascii 20),
    created-at: uint,
    distributed-at: (optional uint)
  }
)

(define-map beneficiaries
  { beneficiary-id: uint }
  {
    wallet: principal,
    name: (string-ascii 50),
    location: (string-ascii 100),
    verified: bool,
    registered-at: uint,
    total-received: uint
  }
)

(define-map ngo-operators
  { operator: principal }
  { authorized: bool }
)

;; Authorization Functions
(define-private (is-contract-owner (user principal))
  (is-eq user contract-owner)
)

(define-private (is-ngo-operator (user principal))
  (default-to false (get authorized (map-get? ngo-operators { operator: user })))
)

(define-private (is-authorized (user principal))
  (or (is-contract-owner user) (is-ngo-operator user))
)

;; Admin Functions
(define-public (add-ngo-operator (operator principal))
  (begin
    (asserts! (is-contract-owner tx-sender) err-owner-only)
    (ok (map-set ngo-operators { operator: operator } { authorized: true }))
  )
)

(define-public (remove-ngo-operator (operator principal))
  (begin
    (asserts! (is-contract-owner tx-sender) err-owner-only)
    (ok (map-set ngo-operators { operator: operator } { authorized: false }))
  )
)

;; Donation Functions
(define-public (register-donation (donor principal) (amount uint) (purpose (string-ascii 100)))
  (let (
    (donation-id (var-get next-donation-id))
    (current-timestamp u1)
  )
    (asserts! (is-authorized tx-sender) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set donations
      { donation-id: donation-id }
      {
        donor: donor,
        amount: amount,
        purpose: purpose,
        timestamp: current-timestamp,
        allocated: false
      }
    )
    
    (var-set next-donation-id (+ donation-id u1))
    (var-set total-donations-received (+ (var-get total-donations-received) amount))
    
    (ok donation-id)
  )
)

(define-public (create-aid-package (amount uint) (description (string-ascii 200)))
  (let (
    (package-id (var-get next-package-id))
    (current-timestamp u1)
  )
    (asserts! (is-authorized tx-sender) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set aid-packages
      { package-id: package-id }
      {
        amount: amount,
        description: description,
        beneficiary-id: none,
        status: "created",
        created-at: current-timestamp,
        distributed-at: none
      }
    )
    
    (var-set next-package-id (+ package-id u1))
    
    (ok package-id)
  )
)

;; Beneficiary Functions
(define-public (register-beneficiary (wallet principal) (name (string-ascii 50)) (location (string-ascii 100)))
  (let (
    (beneficiary-id (var-get next-beneficiary-id))
    (current-timestamp u1)
  )
    (asserts! (is-authorized tx-sender) err-unauthorized)
    
    (map-set beneficiaries
      { beneficiary-id: beneficiary-id }
      {
        wallet: wallet,
        name: name,
        location: location,
        verified: false,
        registered-at: current-timestamp,
        total-received: u0
      }
    )
    
    (var-set next-beneficiary-id (+ beneficiary-id u1))
    
    (ok beneficiary-id)
  )
)

(define-public (verify-beneficiary (beneficiary-id uint))
  (let (
    (beneficiary-data (unwrap! (map-get? beneficiaries { beneficiary-id: beneficiary-id }) err-not-found))
  )
    (asserts! (is-authorized tx-sender) err-unauthorized)
    
    (map-set beneficiaries
      { beneficiary-id: beneficiary-id }
      (merge beneficiary-data { verified: true })
    )
    
    (ok true)
  )
)

;; Distribution Functions
(define-public (assign-aid-to-beneficiary (package-id uint) (beneficiary-id uint))
  (let (
    (package-data (unwrap! (map-get? aid-packages { package-id: package-id }) err-not-found))
    (beneficiary-data (unwrap! (map-get? beneficiaries { beneficiary-id: beneficiary-id }) err-not-found))
  )
    (asserts! (is-authorized tx-sender) err-unauthorized)
    (asserts! (get verified beneficiary-data) err-unauthorized)
    (asserts! (is-eq (get status package-data) "created") err-invalid-status)
    
    (map-set aid-packages
      { package-id: package-id }
      (merge package-data {
        beneficiary-id: (some beneficiary-id),
        status: "assigned"
      })
    )
    
    (ok true)
  )
)

(define-public (distribute-aid (package-id uint))
  (let (
    (package-data (unwrap! (map-get? aid-packages { package-id: package-id }) err-not-found))
    (beneficiary-id (unwrap! (get beneficiary-id package-data) err-not-found))
    (beneficiary-data (unwrap! (map-get? beneficiaries { beneficiary-id: beneficiary-id }) err-not-found))
    (current-timestamp u1)
  )
    (asserts! (is-authorized tx-sender) err-unauthorized)
    (asserts! (is-eq (get status package-data) "assigned") err-invalid-status)
    
    (map-set aid-packages
      { package-id: package-id }
      (merge package-data {
        status: "distributed",
        distributed-at: (some current-timestamp)
      })
    )
    
    (map-set beneficiaries
      { beneficiary-id: beneficiary-id }
      (merge beneficiary-data {
        total-received: (+ (get total-received beneficiary-data) (get amount package-data))
      })
    )
    
    (var-set total-aid-distributed (+ (var-get total-aid-distributed) (get amount package-data)))
    
    (ok true)
  )
)

;; Read-only Functions
(define-read-only (get-donation (donation-id uint))
  (map-get? donations { donation-id: donation-id })
)

(define-read-only (get-aid-package (package-id uint))
  (map-get? aid-packages { package-id: package-id })
)

(define-read-only (get-beneficiary (beneficiary-id uint))
  (map-get? beneficiaries { beneficiary-id: beneficiary-id })
)

(define-read-only (get-ngo-operator-status (operator principal))
  (default-to { authorized: false } (map-get? ngo-operators { operator: operator }))
)

(define-read-only (get-total-donations)
  (var-get total-donations-received)
)

(define-read-only (get-total-distributed)
  (var-get total-aid-distributed)
)

(define-read-only (get-next-ids)
  {
    next-donation-id: (var-get next-donation-id),
    next-package-id: (var-get next-package-id),
    next-beneficiary-id: (var-get next-beneficiary-id)
  }
)

;; title: baggage-tracker
;; version: 1.0.0
;; summary: Airline baggage tracking and reunification system
;; description: Tracks baggage location, detects misrouting, coordinates reunification, processes claims, and optimizes handling efficiency

;; ====================================
;; Constants
;; ====================================

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-not-authorized-airline (err u105))
(define-constant err-claim-already-filed (err u106))
(define-constant err-invalid-claim (err u107))

;; Baggage status codes
(define-constant status-checked-in u1)
(define-constant status-in-transit u2)
(define-constant status-arrived u3)
(define-constant status-delivered u4)
(define-constant status-misrouted u5)
(define-constant status-lost u6)
(define-constant status-damaged u7)

;; Claim status codes
(define-constant claim-pending u1)
(define-constant claim-investigating u2)
(define-constant claim-approved u3)
(define-constant claim-denied u4)
(define-constant claim-resolved u5)

;; ====================================
;; Data Variables
;; ====================================

(define-data-var baggage-counter uint u0)
(define-data-var claim-counter uint u0)
(define-data-var reunification-counter uint u0)
(define-data-var total-misrouted uint u0)
(define-data-var total-delivered uint u0)
(define-data-var location-update-counter uint u0)

;; ====================================
;; Data Maps
;; ====================================

;; Main baggage registry
(define-map baggage-records
  { bag-tag: (string-ascii 20) }
  {
    passenger: principal,
    flight-number: (string-ascii 10),
    route: (string-ascii 50),
    status: uint,
    current-location: (string-ascii 50),
    last-scan-time: uint,
    is-misrouted: bool,
    registered-time: uint
  }
)

;; Location tracking history
(define-map location-history
  { update-id: uint }
  {
    bag-tag: (string-ascii 20),
    location: (string-ascii 50),
    timestamp: uint,
    scanned-by: principal
  }
)

;; Claims management
(define-map claims
  { claim-id: uint }
  {
    bag-tag: (string-ascii 20),
    passenger: principal,
    claim-type: (string-ascii 20),
    description: (string-ascii 200),
    compensation-amount: uint,
    status: uint,
    filed-at: uint,
    resolved-at: uint
  }
)

;; Reunification coordination
(define-map reunification-logs
  { reunification-id: uint }
  {
    bag-tag: (string-ascii 20),
    passenger: principal,
    from-location: (string-ascii 50),
    to-location: (string-ascii 50),
    initiated-at: uint,
    delivered-at: uint,
    status: (string-ascii 20)
  }
)

;; Authorized airlines
(define-map authorized-airlines
  { airline: principal }
  { is-authorized: bool, airline-code: (string-ascii 5) }
)

;; Bag-to-claim mapping
(define-map bag-claims
  { bag-tag: (string-ascii 20) }
  { claim-id: uint, has-claim: bool }
)

;; ====================================
;; Administrative Functions
;; ====================================

;; Authorize airline to update baggage records
(define-public (authorize-airline (airline principal) (airline-code (string-ascii 5)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-airlines
      { airline: airline }
      { is-authorized: true, airline-code: airline-code }
    )
    (ok true)
  )
)

;; Revoke airline authorization
(define-public (revoke-airline (airline principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-airlines
      { airline: airline }
      { is-authorized: false, airline-code: "" }
    )
    (ok true)
  )
)

;; ====================================
;; Baggage Management Functions
;; ====================================

;; Register new baggage
(define-public (register-baggage (bag-tag (string-ascii 20)) (passenger principal) (flight-number (string-ascii 10)) (route (string-ascii 50)))
  (let
    (
      (current-time block-height)
    )
    (asserts! (is-authorized-airline tx-sender) err-not-authorized-airline)
    (asserts! (is-none (map-get? baggage-records { bag-tag: bag-tag })) err-already-exists)
    
    (map-set baggage-records
      { bag-tag: bag-tag }
      {
        passenger: passenger,
        flight-number: flight-number,
        route: route,
        status: status-checked-in,
        current-location: "Check-in",
        last-scan-time: current-time,
        is-misrouted: false,
        registered-time: current-time
      }
    )
    
    (var-set baggage-counter (+ (var-get baggage-counter) u1))
    (ok true)
  )
)

;; Update baggage location
(define-public (update-location (bag-tag (string-ascii 20)) (location (string-ascii 50)) (timestamp uint))
  (let
    (
      (baggage (unwrap! (map-get? baggage-records { bag-tag: bag-tag }) err-not-found))
      (update-id (+ (var-get location-update-counter) u1))
    )
    (asserts! (is-authorized-airline tx-sender) err-not-authorized-airline)
    
    ;; Update baggage record
    (map-set baggage-records
      { bag-tag: bag-tag }
      (merge baggage {
        current-location: location,
        last-scan-time: timestamp,
        status: status-in-transit
      })
    )
    
    ;; Record in location history
    (map-set location-history
      { update-id: update-id }
      {
        bag-tag: bag-tag,
        location: location,
        timestamp: timestamp,
        scanned-by: tx-sender
      }
    )
    
    (var-set location-update-counter update-id)
    (ok true)
  )
)

;; Update baggage status
(define-public (update-status (bag-tag (string-ascii 20)) (new-status uint))
  (let
    (
      (baggage (unwrap! (map-get? baggage-records { bag-tag: bag-tag }) err-not-found))
    )
    (asserts! (is-authorized-airline tx-sender) err-not-authorized-airline)
    (asserts! (is-valid-status new-status) err-invalid-status)
    
    (map-set baggage-records
      { bag-tag: bag-tag }
      (merge baggage { status: new-status })
    )
    
    ;; Update delivered counter if status is delivered
    (if (is-eq new-status status-delivered)
      (var-set total-delivered (+ (var-get total-delivered) u1))
      true
    )
    
    (ok true)
  )
)

;; Flag baggage as misrouted
(define-public (flag-misrouting (bag-tag (string-ascii 20)) (reason (string-ascii 200)))
  (let
    (
      (baggage (unwrap! (map-get? baggage-records { bag-tag: bag-tag }) err-not-found))
    )
    (asserts! (is-authorized-airline tx-sender) err-not-authorized-airline)
    
    (map-set baggage-records
      { bag-tag: bag-tag }
      (merge baggage {
        is-misrouted: true,
        status: status-misrouted
      })
    )
    
    (var-set total-misrouted (+ (var-get total-misrouted) u1))
    (ok true)
  )
)

;; ====================================
;; Reunification Functions
;; ====================================

;; Initiate reunification process
(define-public (initiate-reunification (bag-tag (string-ascii 20)) (to-location (string-ascii 50)))
  (let
    (
      (baggage (unwrap! (map-get? baggage-records { bag-tag: bag-tag }) err-not-found))
      (reunification-id (+ (var-get reunification-counter) u1))
    )
    (asserts! (is-authorized-airline tx-sender) err-not-authorized-airline)
    (asserts! (get is-misrouted baggage) err-invalid-status)
    
    (map-set reunification-logs
      { reunification-id: reunification-id }
      {
        bag-tag: bag-tag,
        passenger: (get passenger baggage),
        from-location: (get current-location baggage),
        to-location: to-location,
        initiated-at: block-height,
        delivered-at: u0,
        status: "In-Progress"
      }
    )
    
    (var-set reunification-counter reunification-id)
    (ok reunification-id)
  )
)

;; Confirm delivery to passenger
(define-public (confirm-delivery (bag-tag (string-ascii 20)) (reunification-id uint))
  (let
    (
      (baggage (unwrap! (map-get? baggage-records { bag-tag: bag-tag }) err-not-found))
      (reunification (unwrap! (map-get? reunification-logs { reunification-id: reunification-id }) err-not-found))
    )
    (asserts! (is-authorized-airline tx-sender) err-not-authorized-airline)
    
    ;; Update baggage status
    (map-set baggage-records
      { bag-tag: bag-tag }
      (merge baggage {
        status: status-delivered,
        is-misrouted: false
      })
    )
    
    ;; Update reunification log
    (map-set reunification-logs
      { reunification-id: reunification-id }
      (merge reunification {
        delivered-at: block-height,
        status: "Completed"
      })
    )
    
    (var-set total-delivered (+ (var-get total-delivered) u1))
    (ok true)
  )
)

;; ====================================
;; Claims Processing Functions
;; ====================================

;; File lost baggage claim
(define-public (file-claim (bag-tag (string-ascii 20)) (claim-type (string-ascii 20)) (description (string-ascii 200)) (compensation uint))
  (let
    (
      (baggage (unwrap! (map-get? baggage-records { bag-tag: bag-tag }) err-not-found))
      (claim-id (+ (var-get claim-counter) u1))
      (existing-claim (map-get? bag-claims { bag-tag: bag-tag }))
    )
    (asserts! (is-eq tx-sender (get passenger baggage)) err-unauthorized)
    (asserts! (or (is-none existing-claim) (not (get has-claim (unwrap! existing-claim err-not-found)))) err-claim-already-filed)
    
    (map-set claims
      { claim-id: claim-id }
      {
        bag-tag: bag-tag,
        passenger: tx-sender,
        claim-type: claim-type,
        description: description,
        compensation-amount: compensation,
        status: claim-pending,
        filed-at: block-height,
        resolved-at: u0
      }
    )
    
    (map-set bag-claims
      { bag-tag: bag-tag }
      { claim-id: claim-id, has-claim: true }
    )
    
    (var-set claim-counter claim-id)
    (ok claim-id)
  )
)

;; Update claim status
(define-public (update-claim-status (claim-id uint) (new-status uint))
  (let
    (
      (claim (unwrap! (map-get? claims { claim-id: claim-id }) err-not-found))
    )
    (asserts! (is-authorized-airline tx-sender) err-not-authorized-airline)
    
    (map-set claims
      { claim-id: claim-id }
      (merge claim { status: new-status })
    )
    (ok true)
  )
)

;; Approve claim
(define-public (approve-claim (claim-id uint))
  (let
    (
      (claim (unwrap! (map-get? claims { claim-id: claim-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set claims
      { claim-id: claim-id }
      (merge claim {
        status: claim-approved,
        resolved-at: block-height
      })
    )
    (ok true)
  )
)

;; Deny claim
(define-public (deny-claim (claim-id uint))
  (let
    (
      (claim (unwrap! (map-get? claims { claim-id: claim-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set claims
      { claim-id: claim-id }
      (merge claim {
        status: claim-denied,
        resolved-at: block-height
      })
    )
    (ok true)
  )
)

;; ====================================
;; Read-Only Functions
;; ====================================

;; Get baggage information
(define-read-only (get-baggage-info (bag-tag (string-ascii 20)))
  (ok (unwrap! (map-get? baggage-records { bag-tag: bag-tag }) err-not-found))
)

;; Get location history entry
(define-read-only (get-location-update (update-id uint))
  (ok (unwrap! (map-get? location-history { update-id: update-id }) err-not-found))
)

;; Get claim details
(define-read-only (get-claim-info (claim-id uint))
  (ok (unwrap! (map-get? claims { claim-id: claim-id }) err-not-found))
)

;; Get reunification log
(define-read-only (get-reunification-info (reunification-id uint))
  (ok (unwrap! (map-get? reunification-logs { reunification-id: reunification-id }) err-not-found))
)

;; Get total registered baggage
(define-read-only (get-total-baggage)
  (ok (var-get baggage-counter))
)

;; Get total misrouted count
(define-read-only (get-misrouted-count)
  (ok (var-get total-misrouted))
)

;; Get total delivered count
(define-read-only (get-delivered-count)
  (ok (var-get total-delivered))
)

;; Get total claims
(define-read-only (get-total-claims)
  (ok (var-get claim-counter))
)

;; Get total location updates
(define-read-only (get-total-location-updates)
  (ok (var-get location-update-counter))
)

;; Get handling metrics
(define-read-only (get-handling-metrics)
  (ok {
    total-baggage: (var-get baggage-counter),
    total-delivered: (var-get total-delivered),
    total-misrouted: (var-get total-misrouted),
    total-claims: (var-get claim-counter),
    total-reunifications: (var-get reunification-counter)
  })
)

;; Check if airline is authorized
(define-read-only (check-airline-authorization (airline principal))
  (match (map-get? authorized-airlines { airline: airline })
    auth (ok (get is-authorized auth))
    (ok false)
  )
)

;; Get claim for baggage
(define-read-only (get-bag-claim (bag-tag (string-ascii 20)))
  (ok (map-get? bag-claims { bag-tag: bag-tag }))
)

;; ====================================
;; Private Helper Functions
;; ====================================

;; Check if airline is authorized
(define-private (is-authorized-airline (airline principal))
  (match (map-get? authorized-airlines { airline: airline })
    auth (get is-authorized auth)
    false
  )
)

;; Validate status code
(define-private (is-valid-status (status-code uint))
  (or
    (is-eq status-code status-checked-in)
    (is-eq status-code status-in-transit)
    (is-eq status-code status-arrived)
    (is-eq status-code status-delivered)
    (is-eq status-code status-misrouted)
    (is-eq status-code status-lost)
    (is-eq status-code status-damaged)
  )
)

;; Calculate misrouting rate (as percentage * 100)
(define-private (calculate-misrouting-rate)
  (let
    (
      (total (var-get baggage-counter))
      (misrouted (var-get total-misrouted))
    )
    (if (> total u0)
      (/ (* misrouted u10000) total)
      u0
    )
  )
)


;; Tokenized Electricity Metering System
;; A prepaid power credit management system with consumption tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-meter-not-found (err u101))
(define-constant err-meter-already-exists (err u102))
(define-constant err-insufficient-credits (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-not-meter-owner (err u105))
(define-constant err-meter-inactive (err u106))
(define-constant err-invalid-tariff (err u107))
(define-constant err-transfer-failed (err u108))
(define-constant err-invalid-meter-id (err u109))
(define-constant err-consumption-limit-exceeded (err u110))

;; Data Variables
(define-data-var base-tariff-rate uint u100) ;; Base price per kWh in micro-units
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee
(define-data-var emergency-credit-limit uint u100) ;; Emergency credit allowance
(define-data-var total-meters-registered uint u0)
(define-data-var total-credits-purchased uint u0)
(define-data-var total-power-consumed uint u0)
(define-data-var system-active bool true)

;; Data Maps
(define-map meters
  { meter-id: (string-ascii 64) }
  {
    owner: principal,
    credit-balance: uint,
    total-consumed: uint,
    registration-block: uint,
    last-consumption-block: uint,
    is-active: bool,
    emergency-credit-used: uint,
    custom-tariff-rate: (optional uint)
  }
)

(define-map consumption-records
  { meter-id: (string-ascii 64), record-id: uint }
  {
    amount: uint,
    timestamp: uint,
    remaining-balance: uint,
    rate-applied: uint
  }
)

(define-map meter-consumption-count
  { meter-id: (string-ascii 64) }
  { count: uint }
)

(define-map purchase-history
  { meter-id: (string-ascii 64), purchase-id: uint }
  {
    amount: uint,
    timestamp: uint,
    purchaser: principal
  }
)

(define-map meter-purchase-count
  { meter-id: (string-ascii 64) }
  { count: uint }
)

(define-map user-meters
  { user: principal, index: uint }
  { meter-id: (string-ascii 64) }
)

(define-map user-meter-count
  { user: principal }
  { count: uint }
)

;; Private Functions

(define-private (get-applicable-tariff (meter-id (string-ascii 64)))
  (let
    (
      (meter-data (unwrap! (map-get? meters { meter-id: meter-id }) (var-get base-tariff-rate)))
      (custom-rate (get custom-tariff-rate meter-data))
    )
    (default-to (var-get base-tariff-rate) custom-rate)
  )
)

(define-private (calculate-cost (kwh-amount uint) (rate uint))
  (* kwh-amount rate)
)

(define-private (increment-consumption-count (meter-id (string-ascii 64)))
  (let
    (
      (current-count (default-to u0 (get count (map-get? meter-consumption-count { meter-id: meter-id }))))
    )
    (map-set meter-consumption-count
      { meter-id: meter-id }
      { count: (+ current-count u1) }
    )
    current-count
  )
)

(define-private (increment-purchase-count (meter-id (string-ascii 64)))
  (let
    (
      (current-count (default-to u0 (get count (map-get? meter-purchase-count { meter-id: meter-id }))))
    )
    (map-set meter-purchase-count
      { meter-id: meter-id }
      { count: (+ current-count u1) }
    )
    current-count
  )
)

(define-private (add-user-meter (user principal) (meter-id (string-ascii 64)))
  (let
    (
      (current-count (default-to u0 (get count (map-get? user-meter-count { user: user }))))
    )
    (map-set user-meters
      { user: user, index: current-count }
      { meter-id: meter-id }
    )
    (map-set user-meter-count
      { user: user }
      { count: (+ current-count u1) }
    )
    true
  )
)

;; Public Functions

;; Register a new electricity meter
(define-public (register-meter (meter-id (string-ascii 64)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (var-get system-active) err-meter-inactive)
    (asserts! (> (len meter-id) u0) err-invalid-meter-id)
    (asserts! (is-none (map-get? meters { meter-id: meter-id })) err-meter-already-exists)
    
    (map-set meters
      { meter-id: meter-id }
      {
        owner: caller,
        credit-balance: u0,
        total-consumed: u0,
        registration-block: stacks-block-height,
        last-consumption-block: u0,
        is-active: true,
        emergency-credit-used: u0,
        custom-tariff-rate: none
      }
    )
    
    (add-user-meter caller meter-id)
    (var-set total-meters-registered (+ (var-get total-meters-registered) u1))
    (ok true)
  )
)

;; Purchase power credits for a meter
(define-public (purchase-credits (credit-amount uint) (meter-id (string-ascii 64)))
  (let
    (
      (meter-data (unwrap! (map-get? meters { meter-id: meter-id }) err-meter-not-found))
      (current-balance (get credit-balance meter-data))
      (purchase-id (increment-purchase-count meter-id))
    )
    (asserts! (var-get system-active) err-meter-inactive)
    (asserts! (> credit-amount u0) err-invalid-amount)
    (asserts! (get is-active meter-data) err-meter-inactive)
    
    (map-set meters
      { meter-id: meter-id }
      (merge meter-data { credit-balance: (+ current-balance credit-amount) })
    )
    
    (map-set purchase-history
      { meter-id: meter-id, purchase-id: purchase-id }
      {
        amount: credit-amount,
        timestamp: stacks-block-height,
        purchaser: tx-sender
      }
    )
    
    (var-set total-credits-purchased (+ (var-get total-credits-purchased) credit-amount))
    (ok credit-amount)
  )
)

;; Consume power and deduct credits
(define-public (consume-power (kwh-amount uint) (meter-id (string-ascii 64)))
  (let
    (
      (meter-data (unwrap! (map-get? meters { meter-id: meter-id }) err-meter-not-found))
      (current-balance (get credit-balance meter-data))
      (tariff-rate (get-applicable-tariff meter-id))
      (cost (calculate-cost kwh-amount tariff-rate))
      (record-id (increment-consumption-count meter-id))
    )
    (asserts! (var-get system-active) err-meter-inactive)
    (asserts! (> kwh-amount u0) err-invalid-amount)
    (asserts! (get is-active meter-data) err-meter-inactive)
    (asserts! (>= current-balance cost) err-insufficient-credits)
    
    (let
      (
        (new-balance (- current-balance cost))
        (new-total-consumed (+ (get total-consumed meter-data) kwh-amount))
      )
      (map-set meters
        { meter-id: meter-id }
        (merge meter-data {
          credit-balance: new-balance,
          total-consumed: new-total-consumed,
          last-consumption-block: stacks-block-height
        })
      )
      
      (map-set consumption-records
        { meter-id: meter-id, record-id: record-id }
        {
          amount: kwh-amount,
          timestamp: stacks-block-height,
          remaining-balance: new-balance,
          rate-applied: tariff-rate
        }
      )
      
      (var-set total-power-consumed (+ (var-get total-power-consumed) kwh-amount))
      (ok { consumed: kwh-amount, cost: cost, balance: new-balance })
    )
  )
)

;; Transfer credits between meters
(define-public (transfer-credits (from-meter (string-ascii 64)) (to-meter (string-ascii 64)) (amount uint))
  (let
    (
      (from-data (unwrap! (map-get? meters { meter-id: from-meter }) err-meter-not-found))
      (to-data (unwrap! (map-get? meters { meter-id: to-meter }) err-meter-not-found))
      (from-balance (get credit-balance from-data))
      (to-balance (get credit-balance to-data))
    )
    (asserts! (var-get system-active) err-meter-inactive)
    (asserts! (is-eq tx-sender (get owner from-data)) err-not-meter-owner)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= from-balance amount) err-insufficient-credits)
    (asserts! (get is-active from-data) err-meter-inactive)
    (asserts! (get is-active to-data) err-meter-inactive)
    
    (map-set meters
      { meter-id: from-meter }
      (merge from-data { credit-balance: (- from-balance amount) })
    )
    
    (map-set meters
      { meter-id: to-meter }
      (merge to-data { credit-balance: (+ to-balance amount) })
    )
    
    (ok true)
  )
)

;; Use emergency credit
(define-public (use-emergency-credit (meter-id (string-ascii 64)))
  (let
    (
      (meter-data (unwrap! (map-get? meters { meter-id: meter-id }) err-meter-not-found))
      (emergency-used (get emergency-credit-used meter-data))
      (emergency-limit (var-get emergency-credit-limit))
    )
    (asserts! (var-get system-active) err-meter-inactive)
    (asserts! (is-eq tx-sender (get owner meter-data)) err-not-meter-owner)
    (asserts! (is-eq emergency-used u0) err-consumption-limit-exceeded)
    (asserts! (get is-active meter-data) err-meter-inactive)
    
    (map-set meters
      { meter-id: meter-id }
      (merge meter-data {
        credit-balance: (+ (get credit-balance meter-data) emergency-limit),
        emergency-credit-used: emergency-limit
      })
    )
    
    (ok emergency-limit)
  )
)

;; Repay emergency credit
(define-public (repay-emergency-credit (meter-id (string-ascii 64)) (amount uint))
  (let
    (
      (meter-data (unwrap! (map-get? meters { meter-id: meter-id }) err-meter-not-found))
      (emergency-used (get emergency-credit-used meter-data))
      (current-balance (get credit-balance meter-data))
    )
    (asserts! (var-get system-active) err-meter-inactive)
    (asserts! (> emergency-used u0) err-invalid-amount)
    (asserts! (>= amount emergency-used) err-invalid-amount)
    (asserts! (>= current-balance amount) err-insufficient-credits)
    
    (map-set meters
      { meter-id: meter-id }
      (merge meter-data {
        credit-balance: (- current-balance emergency-used),
        emergency-credit-used: u0
      })
    )
    
    (ok true)
  )
)

;; Deactivate a meter
(define-public (deactivate-meter (meter-id (string-ascii 64)))
  (let
    (
      (meter-data (unwrap! (map-get? meters { meter-id: meter-id }) err-meter-not-found))
    )
    (asserts! (is-eq tx-sender (get owner meter-data)) err-not-meter-owner)
    
    (map-set meters
      { meter-id: meter-id }
      (merge meter-data { is-active: false })
    )
    
    (ok true)
  )
)

;; Reactivate a meter
(define-public (reactivate-meter (meter-id (string-ascii 64)))
  (let
    (
      (meter-data (unwrap! (map-get? meters { meter-id: meter-id }) err-meter-not-found))
    )
    (asserts! (is-eq tx-sender (get owner meter-data)) err-not-meter-owner)
    
    (map-set meters
      { meter-id: meter-id }
      (merge meter-data { is-active: true })
    )
    
    (ok true)
  )
)

;; Administrative Functions

;; Update base tariff rate
(define-public (update-base-tariff (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-rate u0) err-invalid-tariff)
    (var-set base-tariff-rate new-rate)
    (ok true)
  )
)

;; Set custom tariff for specific meter
(define-public (set-custom-tariff (meter-id (string-ascii 64)) (custom-rate uint))
  (let
    (
      (meter-data (unwrap! (map-get? meters { meter-id: meter-id }) err-meter-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> custom-rate u0) err-invalid-tariff)
    
    (map-set meters
      { meter-id: meter-id }
      (merge meter-data { custom-tariff-rate: (some custom-rate) })
    )
    
    (ok true)
  )
)

;; Remove custom tariff
(define-public (remove-custom-tariff (meter-id (string-ascii 64)))
  (let
    (
      (meter-data (unwrap! (map-get? meters { meter-id: meter-id }) err-meter-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set meters
      { meter-id: meter-id }
      (merge meter-data { custom-tariff-rate: none })
    )
    
    (ok true)
  )
)

;; Update platform fee
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u100) err-invalid-amount)
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

;; Update emergency credit limit
(define-public (update-emergency-limit (new-limit uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-limit u0) err-invalid-amount)
    (var-set emergency-credit-limit new-limit)
    (ok true)
  )
)

;; Toggle system status
(define-public (toggle-system-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set system-active (not (var-get system-active)))
    (ok (var-get system-active))
  )
)

;; Read-only Functions

;; Get meter details
(define-read-only (get-meter-info (meter-id (string-ascii 64)))
  (ok (unwrap! (map-get? meters { meter-id: meter-id }) err-meter-not-found))
)

;; Check credit balance
(define-read-only (check-balance (meter-id (string-ascii 64)))
  (ok (get credit-balance (unwrap! (map-get? meters { meter-id: meter-id }) err-meter-not-found)))
)

;; Get consumption record
(define-read-only (get-consumption-record (meter-id (string-ascii 64)) (record-id uint))
  (ok (unwrap! (map-get? consumption-records { meter-id: meter-id, record-id: record-id }) err-meter-not-found))
)

;; Get purchase record
(define-read-only (get-purchase-record (meter-id (string-ascii 64)) (purchase-id uint))
  (ok (unwrap! (map-get? purchase-history { meter-id: meter-id, purchase-id: purchase-id }) err-meter-not-found))
)

;; Get consumption count
(define-read-only (get-consumption-count (meter-id (string-ascii 64)))
  (ok (default-to u0 (get count (map-get? meter-consumption-count { meter-id: meter-id }))))
)

;; Get purchase count
(define-read-only (get-purchase-count (meter-id (string-ascii 64)))
  (ok (default-to u0 (get count (map-get? meter-purchase-count { meter-id: meter-id }))))
)

;; Get user meter by index
(define-read-only (get-user-meter (user principal) (index uint))
  (ok (unwrap! (map-get? user-meters { user: user, index: index }) err-meter-not-found))
)

;; Get user meter count
(define-read-only (get-user-meter-count (user principal))
  (ok (default-to u0 (get count (map-get? user-meter-count { user: user }))))
)

;; Get current tariff rate
(define-read-only (get-tariff-rate (meter-id (string-ascii 64)))
  (ok (get-applicable-tariff meter-id))
)

;; Get base tariff
(define-read-only (get-base-tariff)
  (ok (var-get base-tariff-rate))
)

;; Get platform fee
(define-read-only (get-platform-fee)
  (ok (var-get platform-fee-percentage))
)

;; Get emergency credit limit
(define-read-only (get-emergency-limit)
  (ok (var-get emergency-credit-limit))
)

;; Get system statistics
(define-read-only (get-system-stats)
  (ok {
    total-meters: (var-get total-meters-registered),
    total-credits: (var-get total-credits-purchased),
    total-consumed: (var-get total-power-consumed),
    system-active: (var-get system-active)
  })
)

;; Check if system is active
(define-read-only (is-system-active)
  (ok (var-get system-active))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: power-credit-meter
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


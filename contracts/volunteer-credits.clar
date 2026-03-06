;; Volunteer Credits NGO System
;; A smart contract for managing volunteer hours and redeemable credit tokens

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-VOLUNTEER-NOT-FOUND (err u101))
(define-constant ERR-VOLUNTEER-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-HOURS (err u103))
(define-constant ERR-HOUR-LOG-NOT-FOUND (err u104))
(define-constant ERR-ALREADY-VERIFIED (err u105))
(define-constant ERR-INSUFFICIENT-CREDITS (err u106))
(define-constant ERR-REDEMPTION-NOT-FOUND (err u107))
(define-constant ERR-INVALID-AMOUNT (err u108))
(define-constant ERR-NOT-ADMIN (err u109))
(define-constant ERR-CONTRACT-PAUSED (err u110))
(define-constant ERR-REDEMPTION-REQUEST-NOT-FOUND (err u111))
(define-constant ERR-REDEMPTION-UNAVAILABLE (err u112))
(define-constant ERR-INVALID-RATE (err u113))

;; Data Variables
(define-data-var credits-per-hour uint u100)
(define-data-var total-credits-issued uint u0)
(define-data-var total-volunteers uint u0)
(define-data-var total-hour-logs uint u0)
(define-data-var total-redemptions uint u0)
(define-data-var total-redemption-requests uint u0)
(define-data-var contract-paused bool false)

;; Data Maps

;; Volunteer profiles
(define-map volunteers
  principal
  {
    name: (string-ascii 100),
    registered-at: uint,
    total-hours: uint,
    total-credits: uint,
    available-credits: uint,
    reputation-score: uint,
    is-active: bool
  }
)

;; Admin management
(define-map admins principal bool)

;; Hour logs for tracking volunteer service sessions
(define-map hour-logs
  uint
  {
    volunteer: principal,
    hours: uint,
    activity-description: (string-ascii 200),
    location: (string-ascii 100),
    logged-at: uint,
    verified: bool,
    verified-by: (optional principal),
    verified-at: (optional uint),
    credits-awarded: uint
  }
)

;; Redemption options catalog
(define-map redemption-options
  uint
  {
    name: (string-ascii 100),
    description: (string-ascii 300),
    credit-cost: uint,
    available: bool,
    created-at: uint,
    total-redeemed: uint
  }
)

;; Redemption requests from volunteers
(define-map redemption-requests
  uint
  {
    volunteer: principal,
    redemption-id: uint,
    credits-spent: uint,
    requested-at: uint,
    processed: bool,
    approved: bool,
    processed-by: (optional principal),
    processed-at: (optional uint)
  }
)

;; Volunteer to hour logs mapping
(define-map volunteer-hour-logs
  { volunteer: principal, log-index: uint }
  uint
)

;; Volunteer redemption history
(define-map volunteer-redemptions
  { volunteer: principal, redemption-index: uint }
  uint
)

;; Initialize contract owner as admin
(map-set admins CONTRACT-OWNER true)

;; Private Functions

(define-private (is-admin (account principal))
  (default-to false (map-get? admins account))
)

(define-private (is-contract-paused)
  (var-get contract-paused)
)

;; Read-Only Functions

(define-read-only (get-volunteer-info (volunteer principal))
  (ok (map-get? volunteers volunteer))
)

(define-read-only (get-volunteer-credits (volunteer principal))
  (ok (get available-credits (default-to 
    { name: "", registered-at: u0, total-hours: u0, total-credits: u0, 
      available-credits: u0, reputation-score: u0, is-active: false }
    (map-get? volunteers volunteer))))
)

(define-read-only (get-hour-log (log-id uint))
  (ok (map-get? hour-logs log-id))
)

(define-read-only (get-redemption-option (redemption-id uint))
  (ok (map-get? redemption-options redemption-id))
)

(define-read-only (get-redemption-request (request-id uint))
  (ok (map-get? redemption-requests request-id))
)

(define-read-only (get-total-credits-issued)
  (ok (var-get total-credits-issued))
)

(define-read-only (get-total-volunteers)
  (ok (var-get total-volunteers))
)

(define-read-only (get-credits-per-hour)
  (ok (var-get credits-per-hour))
)

(define-read-only (check-admin (account principal))
  (ok (is-admin account))
)

(define-read-only (get-contract-status)
  (ok (is-contract-paused))
)

(define-read-only (get-statistics)
  (ok {
    total-volunteers: (var-get total-volunteers),
    total-credits-issued: (var-get total-credits-issued),
    total-hour-logs: (var-get total-hour-logs),
    total-redemptions: (var-get total-redemptions),
    credits-per-hour: (var-get credits-per-hour)
  })
)

;; Public Functions

;; Admin Management
(define-public (add-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set admins new-admin true))
  )
)

(define-public (remove-admin (admin principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq admin CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
    (ok (map-delete admins admin))
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (var-set contract-paused (not (var-get contract-paused))))
  )
)

;; Volunteer Management
(define-public (register-volunteer (volunteer principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-admin tx-sender) ERR-NOT-ADMIN)
    (asserts! (not (is-contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (is-none (map-get? volunteers volunteer)) ERR-VOLUNTEER-ALREADY-EXISTS)
    
    (map-set volunteers volunteer {
      name: name,
      registered-at: burn-block-height,
      total-hours: u0,
      total-credits: u0,
      available-credits: u0,
      reputation-score: u100,
      is-active: true
    })
    
    (var-set total-volunteers (+ (var-get total-volunteers) u1))
    (ok true)
  )
)

(define-public (update-volunteer-status (volunteer principal) (active bool))
  (let
    (
      (volunteer-data (unwrap! (map-get? volunteers volunteer) ERR-VOLUNTEER-NOT-FOUND))
    )
    (asserts! (is-admin tx-sender) ERR-NOT-ADMIN)
    (asserts! (not (is-contract-paused)) ERR-CONTRACT-PAUSED)
    
    (ok (map-set volunteers volunteer (merge volunteer-data { is-active: active })))
  )
)

;; Hour Logging and Verification
(define-public (log-volunteer-hours 
  (hours uint) 
  (activity (string-ascii 200)) 
  (location (string-ascii 100)))
  (let
    (
      (volunteer-data (unwrap! (map-get? volunteers tx-sender) ERR-VOLUNTEER-NOT-FOUND))
      (log-id (var-get total-hour-logs))
    )
    (asserts! (not (is-contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (get is-active volunteer-data) ERR-NOT-AUTHORIZED)
    (asserts! (> hours u0) ERR-INVALID-HOURS)
    
    (map-set hour-logs log-id {
      volunteer: tx-sender,
      hours: hours,
      activity-description: activity,
      location: location,
      logged-at: burn-block-height,
      verified: false,
      verified-by: none,
      verified-at: none,
      credits-awarded: u0
    })
    
    (var-set total-hour-logs (+ log-id u1))
    (ok log-id)
  )
)

(define-public (verify-volunteer-hours (log-id uint) (approved bool))
  (let
    (
      (log-data (unwrap! (map-get? hour-logs log-id) ERR-HOUR-LOG-NOT-FOUND))
      (volunteer (get volunteer log-data))
      (hours (get hours log-data))
      (volunteer-data (unwrap! (map-get? volunteers volunteer) ERR-VOLUNTEER-NOT-FOUND))
      (credits-to-award (* hours (var-get credits-per-hour)))
    )
    (asserts! (is-admin tx-sender) ERR-NOT-ADMIN)
    (asserts! (not (is-contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (not (get verified log-data)) ERR-ALREADY-VERIFIED)
    
    (if approved
      (begin
        (map-set hour-logs log-id (merge log-data {
          verified: true,
          verified-by: (some tx-sender),
          verified-at: (some burn-block-height),
          credits-awarded: credits-to-award
        }))
        
        (map-set volunteers volunteer (merge volunteer-data {
          total-hours: (+ (get total-hours volunteer-data) hours),
          total-credits: (+ (get total-credits volunteer-data) credits-to-award),
          available-credits: (+ (get available-credits volunteer-data) credits-to-award)
        }))
        
        (var-set total-credits-issued (+ (var-get total-credits-issued) credits-to-award))
        (ok credits-to-award)
      )
      (begin
        (map-set hour-logs log-id (merge log-data {
          verified: true,
          verified-by: (some tx-sender),
          verified-at: (some burn-block-height),
          credits-awarded: u0
        }))
        (ok u0)
      )
    )
  )
)

;; Redemption Management
(define-public (create-redemption-option
  (name (string-ascii 100))
  (description (string-ascii 300))
  (credit-cost uint))
  (let
    (
      (redemption-id (var-get total-redemptions))
    )
    (asserts! (is-admin tx-sender) ERR-NOT-ADMIN)
    (asserts! (not (is-contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (> credit-cost u0) ERR-INVALID-AMOUNT)
    
    (map-set redemption-options redemption-id {
      name: name,
      description: description,
      credit-cost: credit-cost,
      available: true,
      created-at: burn-block-height,
      total-redeemed: u0
    })
    
    (var-set total-redemptions (+ redemption-id u1))
    (ok redemption-id)
  )
)

(define-public (update-redemption-availability (redemption-id uint) (available bool))
  (let
    (
      (redemption-data (unwrap! (map-get? redemption-options redemption-id) ERR-REDEMPTION-NOT-FOUND))
    )
    (asserts! (is-admin tx-sender) ERR-NOT-ADMIN)
    (asserts! (not (is-contract-paused)) ERR-CONTRACT-PAUSED)
    
    (ok (map-set redemption-options redemption-id 
      (merge redemption-data { available: available })))
  )
)

(define-public (request-redemption (redemption-id uint))
  (let
    (
      (volunteer-data (unwrap! (map-get? volunteers tx-sender) ERR-VOLUNTEER-NOT-FOUND))
      (redemption-data (unwrap! (map-get? redemption-options redemption-id) ERR-REDEMPTION-NOT-FOUND))
      (credit-cost (get credit-cost redemption-data))
      (request-id (var-get total-redemption-requests))
    )
    (asserts! (not (is-contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (get is-active volunteer-data) ERR-NOT-AUTHORIZED)
    (asserts! (get available redemption-data) ERR-REDEMPTION-UNAVAILABLE)
    (asserts! (>= (get available-credits volunteer-data) credit-cost) ERR-INSUFFICIENT-CREDITS)
    
    (map-set redemption-requests request-id {
      volunteer: tx-sender,
      redemption-id: redemption-id,
      credits-spent: credit-cost,
      requested-at: burn-block-height,
      processed: false,
      approved: false,
      processed-by: none,
      processed-at: none
    })
    
    (var-set total-redemption-requests (+ request-id u1))
    (ok request-id)
  )
)

(define-public (process-redemption-request (request-id uint) (approved bool))
  (let
    (
      (request-data (unwrap! (map-get? redemption-requests request-id) ERR-REDEMPTION-REQUEST-NOT-FOUND))
      (volunteer (get volunteer request-data))
      (redemption-id (get redemption-id request-data))
      (credits-spent (get credits-spent request-data))
      (volunteer-data (unwrap! (map-get? volunteers volunteer) ERR-VOLUNTEER-NOT-FOUND))
      (redemption-data (unwrap! (map-get? redemption-options redemption-id) ERR-REDEMPTION-NOT-FOUND))
    )
    (asserts! (is-admin tx-sender) ERR-NOT-ADMIN)
    (asserts! (not (is-contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (not (get processed request-data)) ERR-ALREADY-VERIFIED)
    
    (if approved
      (begin
        (asserts! (>= (get available-credits volunteer-data) credits-spent) ERR-INSUFFICIENT-CREDITS)
        
        (map-set volunteers volunteer (merge volunteer-data {
          available-credits: (- (get available-credits volunteer-data) credits-spent)
        }))
        
        (map-set redemption-options redemption-id (merge redemption-data {
          total-redeemed: (+ (get total-redeemed redemption-data) u1)
        }))
        
        (map-set redemption-requests request-id (merge request-data {
          processed: true,
          approved: true,
          processed-by: (some tx-sender),
          processed-at: (some burn-block-height)
        }))
        
        (ok true)
      )
      (begin
        (map-set redemption-requests request-id (merge request-data {
          processed: true,
          approved: false,
          processed-by: (some tx-sender),
          processed-at: (some burn-block-height)
        }))
        (ok false)
      )
    )
  )
)

;; Credit Rate Management
(define-public (update-credit-rate (new-rate uint))
  (begin
    (asserts! (is-admin tx-sender) ERR-NOT-ADMIN)
    (asserts! (not (is-contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (> new-rate u0) ERR-INVALID-RATE)
    
    (var-set credits-per-hour new-rate)
    (ok new-rate)
  )
)

;; Reputation Management
(define-public (update-volunteer-reputation (volunteer principal) (new-score uint))
  (let
    (
      (volunteer-data (unwrap! (map-get? volunteers volunteer) ERR-VOLUNTEER-NOT-FOUND))
    )
    (asserts! (is-admin tx-sender) ERR-NOT-ADMIN)
    (asserts! (not (is-contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (<= new-score u1000) ERR-INVALID-AMOUNT)
    
    (ok (map-set volunteers volunteer (merge volunteer-data { reputation-score: new-score })))
  )
)

;; title: volunteer-credits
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


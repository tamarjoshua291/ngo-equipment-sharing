;; NGO Equipment Sharing Platform
;; A decentralized platform for nonprofits to share tools, vehicles, and machinery

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-equipment-unavailable (err u106))
(define-constant err-booking-not-active (err u107))
(define-constant err-invalid-dates (err u108))
(define-constant err-ngo-not-registered (err u109))
(define-constant err-equipment-in-use (err u110))
(define-constant err-invalid-amount (err u111))
(define-constant err-transfer-failed (err u112))
(define-constant err-already-confirmed (err u113))
(define-constant err-dispute-period-active (err u114))

;; Equipment status constants
(define-constant status-available u1)
(define-constant status-booked u2)
(define-constant status-in-use u3)
(define-constant status-maintenance u4)
(define-constant status-unavailable u5)

;; Booking status constants
(define-constant booking-pending u1)
(define-constant booking-confirmed u2)
(define-constant booking-active u3)
(define-constant booking-completed u4)
(define-constant booking-cancelled u5)
(define-constant booking-disputed u6)

;; Data Variables
(define-data-var ngo-counter uint u0)
(define-data-var equipment-counter uint u0)
(define-data-var booking-counter uint u0)
(define-data-var platform-fee-percentage uint u5)
(define-data-var dispute-window uint u144)

;; Data Maps

;; NGO Registry
(define-map ngos
  principal
  {
    ngo-id: uint,
    name: (string-ascii 100),
    registration-block: uint,
    is-verified: bool,
    total-bookings: uint,
    completed-bookings: uint,
    reputation-score: uint,
    is-active: bool
  }
)

;; Equipment Registry
(define-map equipment
  uint
  {
    equipment-id: uint,
    owner: principal,
    name: (string-ascii 100),
    category: (string-ascii 50),
    description: (string-ascii 500),
    daily-rate: uint,
    deposit-amount: uint,
    status: uint,
    registration-block: uint,
    total-bookings: uint,
    total-revenue: uint,
    is-active: bool
  }
)

;; Booking Registry
(define-map bookings
  uint
  {
    booking-id: uint,
    equipment-id: uint,
    renter: principal,
    owner: principal,
    start-block: uint,
    end-block: uint,
    daily-rate: uint,
    total-cost: uint,
    deposit-amount: uint,
    status: uint,
    created-block: uint,
    pickup-confirmed: bool,
    return-confirmed: bool,
    is-disputed: bool
  }
)

;; Payment Escrow
(define-map payment-escrow
  uint
  {
    booking-id: uint,
    total-amount: uint,
    deposit-amount: uint,
    rental-amount: uint,
    is-released: bool
  }
)

;; Equipment Availability
(define-map equipment-bookings
  { equipment-id: uint, block-height: uint }
  { is-booked: bool, booking-id: uint }
)

;; NGO Equipment List
(define-map ngo-equipment-list
  { ngo: principal, equipment-id: uint }
  { is-listed: bool }
)

;; Read-only functions

(define-read-only (get-ngo (ngo-address principal))
  (map-get? ngos ngo-address)
)

(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment equipment-id)
)

(define-read-only (get-booking (booking-id uint))
  (map-get? bookings booking-id)
)

(define-read-only (get-payment-escrow (booking-id uint))
  (map-get? payment-escrow booking-id)
)

(define-read-only (is-equipment-available (equipment-id uint))
  (let
    (
      (equipment-data (unwrap! (get-equipment equipment-id) false))
    )
    (and
      (get is-active equipment-data)
      (is-eq (get status equipment-data) status-available)
    )
  )
)

(define-read-only (get-ngo-counter)
  (var-get ngo-counter)
)

(define-read-only (get-equipment-counter)
  (var-get equipment-counter)
)

(define-read-only (get-booking-counter)
  (var-get booking-counter)
)

(define-read-only (get-platform-fee-percentage)
  (var-get platform-fee-percentage)
)

(define-read-only (calculate-total-cost (daily-rate uint) (duration-blocks uint))
  (let
    (
      (base-cost (* daily-rate duration-blocks))
      (platform-fee (/ (* base-cost (var-get platform-fee-percentage)) u100))
    )
    (+ base-cost platform-fee)
  )
)

(define-read-only (is-ngo-registered (ngo-address principal))
  (is-some (map-get? ngos ngo-address))
)

(define-read-only (get-equipment-owner (equipment-id uint))
  (match (get-equipment equipment-id)
    equipment-data (some (get owner equipment-data))
    none
  )
)

;; Public functions

;; Register NGO
(define-public (register-ngo (name (string-ascii 100)))
  (let
    (
      (ngo-id (+ (var-get ngo-counter) u1))
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? ngos caller)) err-already-exists)
    (map-set ngos caller
      {
        ngo-id: ngo-id,
        name: name,
        registration-block: stacks-block-height,
        is-verified: true,
        total-bookings: u0,
        completed-bookings: u0,
        reputation-score: u100,
        is-active: true
      }
    )
    (var-set ngo-counter ngo-id)
    (ok ngo-id)
  )
)

;; Register Equipment
(define-public (register-equipment
  (name (string-ascii 100))
  (category (string-ascii 50))
  (description (string-ascii 500))
  (daily-rate uint)
  (deposit-amount uint)
)
  (let
    (
      (equipment-id (+ (var-get equipment-counter) u1))
      (caller tx-sender)
    )
    (asserts! (is-some (map-get? ngos caller)) err-ngo-not-registered)
    (asserts! (> daily-rate u0) err-invalid-amount)
    (asserts! (> deposit-amount u0) err-invalid-amount)
    (map-set equipment equipment-id
      {
        equipment-id: equipment-id,
        owner: caller,
        name: name,
        category: category,
        description: description,
        daily-rate: daily-rate,
        deposit-amount: deposit-amount,
        status: status-available,
        registration-block: stacks-block-height,
        total-bookings: u0,
        total-revenue: u0,
        is-active: true
      }
    )
    (map-set ngo-equipment-list { ngo: caller, equipment-id: equipment-id } { is-listed: true })
    (var-set equipment-counter equipment-id)
    (ok equipment-id)
  )
)

;; Create Booking
(define-public (create-booking
  (equipment-id uint)
  (start-block uint)
  (end-block uint)
)
  (let
    (
      (booking-id (+ (var-get booking-counter) u1))
      (caller tx-sender)
      (equipment-data (unwrap! (get-equipment equipment-id) err-not-found))
      (duration (- end-block start-block))
      (total-cost (calculate-total-cost (get daily-rate equipment-data) duration))
      (total-payment (+ total-cost (get deposit-amount equipment-data)))
    )
    (asserts! (is-some (map-get? ngos caller)) err-ngo-not-registered)
    (asserts! (get is-active equipment-data) err-equipment-unavailable)
    (asserts! (is-eq (get status equipment-data) status-available) err-equipment-unavailable)
    (asserts! (< start-block end-block) err-invalid-dates)
    (asserts! (>= start-block stacks-block-height) err-invalid-dates)
    (asserts! (not (is-eq caller (get owner equipment-data))) err-unauthorized)
    
    ;; Transfer payment to contract
    (unwrap! (stx-transfer? total-payment caller (as-contract tx-sender)) err-transfer-failed)
    
    ;; Create booking record
    (map-set bookings booking-id
      {
        booking-id: booking-id,
        equipment-id: equipment-id,
        renter: caller,
        owner: (get owner equipment-data),
        start-block: start-block,
        end-block: end-block,
        daily-rate: (get daily-rate equipment-data),
        total-cost: total-cost,
        deposit-amount: (get deposit-amount equipment-data),
        status: booking-confirmed,
        created-block: stacks-block-height,
        pickup-confirmed: false,
        return-confirmed: false,
        is-disputed: false
      }
    )
    
    ;; Store payment in escrow
    (map-set payment-escrow booking-id
      {
        booking-id: booking-id,
        total-amount: total-payment,
        deposit-amount: (get deposit-amount equipment-data),
        rental-amount: total-cost,
        is-released: false
      }
    )
    
    ;; Update equipment status
    (map-set equipment equipment-id
      (merge equipment-data
        {
          status: status-booked,
          total-bookings: (+ (get total-bookings equipment-data) u1)
        }
      )
    )
    
    ;; Update NGO statistics
    (let
      (
        (renter-ngo (unwrap! (get-ngo caller) err-ngo-not-registered))
      )
      (map-set ngos caller
        (merge renter-ngo
          { total-bookings: (+ (get total-bookings renter-ngo) u1) }
        )
      )
    )
    
    (var-set booking-counter booking-id)
    (ok booking-id)
  )
)

;; Confirm Pickup
(define-public (confirm-pickup (booking-id uint))
  (let
    (
      (booking-data (unwrap! (get-booking booking-id) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner booking-data)) err-unauthorized)
    (asserts! (is-eq (get status booking-data) booking-confirmed) err-invalid-status)
    (asserts! (not (get pickup-confirmed booking-data)) err-already-confirmed)
    (asserts! (>= stacks-block-height (get start-block booking-data)) err-invalid-status)
    
    ;; Update booking
    (map-set bookings booking-id
      (merge booking-data
        {
          status: booking-active,
          pickup-confirmed: true
        }
      )
    )
    
    ;; Update equipment status
    (let
      (
        (equipment-data (unwrap! (get-equipment (get equipment-id booking-data)) err-not-found))
      )
      (map-set equipment (get equipment-id booking-data)
        (merge equipment-data { status: status-in-use })
      )
    )
    
    (ok true)
  )
)

;; Confirm Return
(define-public (confirm-return (booking-id uint) (equipment-damaged bool))
  (let
    (
      (booking-data (unwrap! (get-booking booking-id) err-not-found))
      (escrow-data (unwrap! (get-payment-escrow booking-id) err-not-found))
      (caller tx-sender)
      (deposit-refund (if equipment-damaged u0 (get deposit-amount booking-data)))
      (owner-payment (if equipment-damaged
        (+ (get rental-amount escrow-data) (get deposit-amount booking-data))
        (get rental-amount escrow-data)
      ))
    )
    (asserts! (is-eq caller (get owner booking-data)) err-unauthorized)
    (asserts! (is-eq (get status booking-data) booking-active) err-invalid-status)
    (asserts! (get pickup-confirmed booking-data) err-invalid-status)
    (asserts! (not (get return-confirmed booking-data)) err-already-confirmed)
    
    ;; Pay owner
    (unwrap! (as-contract (stx-transfer? owner-payment tx-sender (get owner booking-data))) err-transfer-failed)
    
    ;; Refund deposit if not damaged
    (if (> deposit-refund u0)
      (unwrap! (as-contract (stx-transfer? deposit-refund tx-sender (get renter booking-data))) err-transfer-failed)
      true
    )
    
    ;; Update booking
    (map-set bookings booking-id
      (merge booking-data
        {
          status: booking-completed,
          return-confirmed: true
        }
      )
    )
    
    ;; Update escrow
    (map-set payment-escrow booking-id
      (merge escrow-data { is-released: true })
    )
    
    ;; Update equipment
    (let
      (
        (equipment-data (unwrap! (get-equipment (get equipment-id booking-data)) err-not-found))
      )
      (map-set equipment (get equipment-id booking-data)
        (merge equipment-data
          {
            status: status-available,
            total-revenue: (+ (get total-revenue equipment-data) (get rental-amount escrow-data))
          }
        )
      )
    )
    
    ;; Update NGO reputation
    (let
      (
        (renter-ngo (unwrap! (get-ngo (get renter booking-data)) err-ngo-not-registered))
      )
      (map-set ngos (get renter booking-data)
        (merge renter-ngo
          {
            completed-bookings: (+ (get completed-bookings renter-ngo) u1),
            reputation-score: (if equipment-damaged
              (if (> (get reputation-score renter-ngo) u10)
                (- (get reputation-score renter-ngo) u10)
                u0
              )
              (if (< (get reputation-score renter-ngo) u95)
                (+ (get reputation-score renter-ngo) u5)
                u100
              )
            )
          }
        )
      )
    )
    
    (ok true)
  )
)

;; Cancel Booking
(define-public (cancel-booking (booking-id uint))
  (let
    (
      (booking-data (unwrap! (get-booking booking-id) err-not-found))
      (escrow-data (unwrap! (get-payment-escrow booking-id) err-not-found))
      (caller tx-sender)
      (is-owner (is-eq caller (get owner booking-data)))
      (is-renter (is-eq caller (get renter booking-data)))
      (refund-amount (get total-amount escrow-data))
    )
    (asserts! (or is-owner is-renter) err-unauthorized)
    (asserts! (is-eq (get status booking-data) booking-confirmed) err-invalid-status)
    (asserts! (< stacks-block-height (get start-block booking-data)) err-invalid-status)
    (asserts! (not (get is-released escrow-data)) err-invalid-status)
    
    ;; Refund renter
    (unwrap! (as-contract (stx-transfer? refund-amount tx-sender (get renter booking-data))) err-transfer-failed)
    
    ;; Update booking status
    (map-set bookings booking-id
      (merge booking-data { status: booking-cancelled })
    )
    
    ;; Update escrow
    (map-set payment-escrow booking-id
      (merge escrow-data { is-released: true })
    )
    
    ;; Update equipment status
    (let
      (
        (equipment-data (unwrap! (get-equipment (get equipment-id booking-data)) err-not-found))
      )
      (map-set equipment (get equipment-id booking-data)
        (merge equipment-data { status: status-available })
      )
    )
    
    (ok true)
  )
)

;; Update Equipment Rate
(define-public (update-equipment-rate (equipment-id uint) (new-daily-rate uint))
  (let
    (
      (equipment-data (unwrap! (get-equipment equipment-id) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner equipment-data)) err-unauthorized)
    (asserts! (> new-daily-rate u0) err-invalid-amount)
    (asserts! (is-eq (get status equipment-data) status-available) err-equipment-in-use)
    
    (map-set equipment equipment-id
      (merge equipment-data { daily-rate: new-daily-rate })
    )
    
    (ok true)
  )
)

;; Mark Equipment for Maintenance
(define-public (mark-equipment-maintenance (equipment-id uint) (is-maintenance bool))
  (let
    (
      (equipment-data (unwrap! (get-equipment equipment-id) err-not-found))
      (caller tx-sender)
      (new-status (if is-maintenance status-maintenance status-available))
    )
    (asserts! (is-eq caller (get owner equipment-data)) err-unauthorized)
    (asserts! (is-eq (get status equipment-data) status-available) err-equipment-in-use)
    
    (map-set equipment equipment-id
      (merge equipment-data { status: new-status })
    )
    
    (ok true)
  )
)

;; Deactivate Equipment
(define-public (deactivate-equipment (equipment-id uint))
  (let
    (
      (equipment-data (unwrap! (get-equipment equipment-id) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner equipment-data)) err-unauthorized)
    (asserts! (is-eq (get status equipment-data) status-available) err-equipment-in-use)
    
    (map-set equipment equipment-id
      (merge equipment-data
        {
          status: status-unavailable,
          is-active: false
        }
      )
    )
    
    (ok true)
  )
)

;; Reactivate Equipment
(define-public (reactivate-equipment (equipment-id uint))
  (let
    (
      (equipment-data (unwrap! (get-equipment equipment-id) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq caller (get owner equipment-data)) err-unauthorized)
    (asserts! (not (get is-active equipment-data)) err-invalid-status)
    
    (map-set equipment equipment-id
      (merge equipment-data
        {
          status: status-available,
          is-active: true
        }
      )
    )
    
    (ok true)
  )
)

;; Update NGO Status
(define-public (update-ngo-status (ngo-address principal) (is-active bool))
  (let
    (
      (ngo-data (unwrap! (get-ngo ngo-address) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set ngos ngo-address
      (merge ngo-data { is-active: is-active })
    )
    
    (ok true)
  )
)

;; Resolve Dispute
(define-public (resolve-dispute (booking-id uint) (refund-to-renter uint))
  (let
    (
      (booking-data (unwrap! (get-booking booking-id) err-not-found))
      (escrow-data (unwrap! (get-payment-escrow booking-id) err-not-found))
      (payment-to-owner (- (get total-amount escrow-data) refund-to-renter))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get is-disputed booking-data) err-invalid-status)
    (asserts! (not (get is-released escrow-data)) err-invalid-status)
    (asserts! (<= (+ refund-to-renter payment-to-owner) (get total-amount escrow-data)) err-invalid-amount)
    
    ;; Pay owner
    (if (> payment-to-owner u0)
      (unwrap! (as-contract (stx-transfer? payment-to-owner tx-sender (get owner booking-data))) err-transfer-failed)
      true
    )
    
    ;; Refund renter
    (if (> refund-to-renter u0)
      (unwrap! (as-contract (stx-transfer? refund-to-renter tx-sender (get renter booking-data))) err-transfer-failed)
      true
    )
    
    ;; Update records
    (map-set bookings booking-id
      (merge booking-data { status: booking-completed })
    )
    
    (map-set payment-escrow booking-id
      (merge escrow-data { is-released: true })
    )
    
    (ok true)
  )
)

;; Update Platform Fee
(define-public (update-platform-fee (new-fee-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-percentage u20) err-invalid-amount)
    (var-set platform-fee-percentage new-fee-percentage)
    (ok true)
  )
)

;; title: ngo-equipment-sharing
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


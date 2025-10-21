;; facility-scheduler
;; Smart contract for managing sports facility bookings and schedules

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-FACILITY-NOT-FOUND (err u404))
(define-constant ERR-BOOKING-NOT-FOUND (err u405))
(define-constant ERR-TIME-SLOT-OCCUPIED (err u406))
(define-constant ERR-INVALID-TIME (err u407))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u408))
(define-constant ERR-BOOKING-TOO-LATE (err u409))
(define-constant ERR-ALREADY-EXISTS (err u410))
(define-constant ERR-INVALID-DURATION (err u411))
(define-constant ERR-FACILITY-UNAVAILABLE (err u412))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Data structures
(define-map facilities
    { facility-id: uint }
    {
        name: (string-ascii 50),
        hourly-rate: uint,
        max-duration: uint,
        is-active: bool,
        owner: principal
    }
)

(define-map bookings
    { booking-id: uint }
    {
        facility-id: uint,
        user: principal,
        start-time: uint,
        duration: uint,
        total-cost: uint,
        status: (string-ascii 20),
        created-at: uint
    }
)

(define-map user-memberships
    { user: principal }
    {
        membership-type: (string-ascii 20),
        discount-rate: uint,
        priority-level: uint,
        is-active: bool
    }
)

(define-map facility-availability
    { facility-id: uint, time-slot: uint }
    { is-booked: bool, booking-id: (optional uint) }
)

;; Data variables
(define-data-var next-facility-id uint u1)
(define-data-var next-booking-id uint u1)
(define-data-var booking-advance-hours uint u24)
(define-data-var cancellation-fee-rate uint u10)

;; Private functions
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-facility-owner (facility-id uint))
    (match (map-get? facilities { facility-id: facility-id })
        facility (is-eq tx-sender (get owner facility))
        false
    )
)

(define-private (calculate-total-cost (facility-id uint) (duration uint) (user principal))
    (let (
        (facility-data (unwrap! (map-get? facilities { facility-id: facility-id }) u0))
        (base-cost (* (get hourly-rate facility-data) duration))
        (membership (map-get? user-memberships { user: user }))
    )
        (match membership
            member-data 
            (if (get is-active member-data)
                (- base-cost (/ (* base-cost (get discount-rate member-data)) u100))
                base-cost
            )
            base-cost
        )
    )
)

(define-private (is-time-slot-available (facility-id uint) (start-time uint) (duration uint))
    (let (
        (end-time (+ start-time duration))
    )
        (is-none (map-get? facility-availability { facility-id: facility-id, time-slot: start-time }))
    )
)

(define-private (validate-booking-time (start-time uint))
    (>= start-time (+ block-height (var-get booking-advance-hours)))
)

;; Public functions

;; Register a new facility
(define-public (register-facility (name (string-ascii 50)) (hourly-rate uint) (max-duration uint))
    (let (
        (facility-id (var-get next-facility-id))
    )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> hourly-rate u0) ERR-INVALID-TIME)
        (asserts! (> max-duration u0) ERR-INVALID-DURATION)
        
        (map-set facilities
            { facility-id: facility-id }
            {
                name: name,
                hourly-rate: hourly-rate,
                max-duration: max-duration,
                is-active: true,
                owner: tx-sender
            }
        )
        
        (var-set next-facility-id (+ facility-id u1))
        (ok facility-id)
    )
)

;; Reserve a facility for a specific time slot
(define-public (reserve-facility (facility-id uint) (start-time uint) (duration uint))
    (let (
        (booking-id (var-get next-booking-id))
        (facility-data (unwrap! (map-get? facilities { facility-id: facility-id }) ERR-FACILITY-NOT-FOUND))
        (total-cost (calculate-total-cost facility-id duration tx-sender))
    )
        ;; Validate inputs
        (asserts! (get is-active facility-data) ERR-FACILITY-UNAVAILABLE)
        (asserts! (> duration u0) ERR-INVALID-DURATION)
        (asserts! (<= duration (get max-duration facility-data)) ERR-INVALID-DURATION)
        (asserts! (validate-booking-time start-time) ERR-BOOKING-TOO-LATE)
        (asserts! (is-time-slot-available facility-id start-time duration) ERR-TIME-SLOT-OCCUPIED)
        
        ;; Create booking record
        (map-set bookings
            { booking-id: booking-id }
            {
                facility-id: facility-id,
                user: tx-sender,
                start-time: start-time,
                duration: duration,
                total-cost: total-cost,
                status: "confirmed",
                created-at: block-height
            }
        )
        
        ;; Mark time slot as booked
        (map-set facility-availability
            { facility-id: facility-id, time-slot: start-time }
            { is-booked: true, booking-id: (some booking-id) }
        )
        
        (var-set next-booking-id (+ booking-id u1))
        (ok booking-id)
    )
)

;; Cancel a reservation
(define-public (cancel-reservation (booking-id uint))
    (let (
        (booking-data (unwrap! (map-get? bookings { booking-id: booking-id }) ERR-BOOKING-NOT-FOUND))
        (cancellation-fee (/ (* (get total-cost booking-data) (var-get cancellation-fee-rate)) u100))
        (refund-amount (- (get total-cost booking-data) cancellation-fee))
    )
        ;; Validate cancellation
        (asserts! (is-eq tx-sender (get user booking-data)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status booking-data) "confirmed") ERR-BOOKING-NOT-FOUND)
        (asserts! (>= (get start-time booking-data) (+ block-height u1)) ERR-BOOKING-TOO-LATE)
        
        ;; Update booking status
        (map-set bookings
            { booking-id: booking-id }
            (merge booking-data { status: "cancelled" })
        )
        
        ;; Free up the time slot
        (map-delete facility-availability
            { facility-id: (get facility-id booking-data), time-slot: (get start-time booking-data) }
        )
        
        (ok refund-amount)
    )
)

;; Register user membership
(define-public (register-membership (user principal) (membership-type (string-ascii 20)) (discount-rate uint) (priority-level uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (<= discount-rate u50) ERR-INVALID-TIME)
        
        (map-set user-memberships
            { user: user }
            {
                membership-type: membership-type,
                discount-rate: discount-rate,
                priority-level: priority-level,
                is-active: true
            }
        )
        (ok true)
    )
)

;; Update facility status
(define-public (update-facility-status (facility-id uint) (is-active bool))
    (let (
        (facility-data (unwrap! (map-get? facilities { facility-id: facility-id }) ERR-FACILITY-NOT-FOUND))
    )
        (asserts! (or (is-contract-owner) (is-facility-owner facility-id)) ERR-NOT-AUTHORIZED)
        
        (map-set facilities
            { facility-id: facility-id }
            (merge facility-data { is-active: is-active })
        )
        (ok true)
    )
)

;; Update booking advance requirement
(define-public (set-booking-advance-hours (hours uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set booking-advance-hours hours)
        (ok true)
    )
)

;; Read-only functions

;; Check availability for a specific time slot
(define-read-only (check-availability (facility-id uint) (start-time uint))
    (let (
        (facility-data (map-get? facilities { facility-id: facility-id }))
        (availability (map-get? facility-availability { facility-id: facility-id, time-slot: start-time }))
    )
        (and 
            (is-some facility-data)
            (get is-active (unwrap! facility-data false))
            (is-none availability)
        )
    )
)

;; Get booking details
(define-read-only (get-booking-details (booking-id uint))
    (map-get? bookings { booking-id: booking-id })
)

;; Get facility information
(define-read-only (get-facility-info (facility-id uint))
    (map-get? facilities { facility-id: facility-id })
)

;; Get user membership details
(define-read-only (get-user-membership (user principal))
    (map-get? user-memberships { user: user })
)

;; Get next facility ID
(define-read-only (get-next-facility-id)
    (var-get next-facility-id)
)

;; Get next booking ID
(define-read-only (get-next-booking-id)
    (var-get next-booking-id)
)

;; Get booking advance hours requirement
(define-read-only (get-booking-advance-hours)
    (var-get booking-advance-hours)
)

;; Calculate cost for a booking
(define-read-only (calculate-booking-cost (facility-id uint) (duration uint) (user principal))
    (calculate-total-cost facility-id duration user)
)

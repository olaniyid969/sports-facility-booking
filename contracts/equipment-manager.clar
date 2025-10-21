;; equipment-manager
;; Smart contract for tracking sports equipment rentals and maintenance

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-EQUIPMENT-NOT-FOUND (err u404))
(define-constant ERR-RENTAL-NOT-FOUND (err u405))
(define-constant ERR-EQUIPMENT-UNAVAILABLE (err u406))
(define-constant ERR-INVALID-QUANTITY (err u407))
(define-constant ERR-INSUFFICIENT-INVENTORY (err u408))
(define-constant ERR-EQUIPMENT-ALREADY-RETURNED (err u409))
(define-constant ERR-MAINTENANCE-IN-PROGRESS (err u410))
(define-constant ERR-INVALID-CONDITION (err u411))
(define-constant ERR-RENTAL-EXPIRED (err u412))
(define-constant ERR-INVALID-DURATION (err u413))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Equipment conditions
(define-constant CONDITION-NEW u1)
(define-constant CONDITION-GOOD u2)
(define-constant CONDITION-FAIR u3)
(define-constant CONDITION-POOR u4)
(define-constant CONDITION-MAINTENANCE u5)

;; Data structures
(define-map equipment-inventory
    { equipment-id: uint }
    {
        name: (string-ascii 50),
        category: (string-ascii 30),
        total-quantity: uint,
        available-quantity: uint,
        rental-rate: uint,
        condition: uint,
        last-maintenance: uint,
        maintenance-interval: uint,
        is-active: bool
    }
)

(define-map equipment-rentals
    { rental-id: uint }
    {
        equipment-id: uint,
        renter: principal,
        quantity: uint,
        rental-start: uint,
        rental-duration: uint,
        rental-rate: uint,
        total-cost: uint,
        status: (string-ascii 20),
        deposit: uint,
        created-at: uint
    }
)

(define-map maintenance-schedule
    { maintenance-id: uint }
    {
        equipment-id: uint,
        scheduled-date: uint,
        maintenance-type: (string-ascii 30),
        estimated-duration: uint,
        status: (string-ascii 20),
        technician: (optional principal),
        cost: uint,
        notes: (string-ascii 200)
    }
)

(define-map equipment-usage-history
    { usage-id: uint }
    {
        equipment-id: uint,
        user: principal,
        usage-date: uint,
        duration: uint,
        condition-before: uint,
        condition-after: uint,
        damage-report: (optional (string-ascii 200))
    }
)

;; Data variables
(define-data-var next-equipment-id uint u1)
(define-data-var next-rental-id uint u1)
(define-data-var next-maintenance-id uint u1)
(define-data-var next-usage-id uint u1)
(define-data-var rental-deposit-rate uint u20)
(define-data-var maintenance-warning-threshold uint u168)

;; Private functions
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-equipment-available (equipment-id uint) (quantity uint))
    (match (map-get? equipment-inventory { equipment-id: equipment-id })
        equipment 
        (and 
            (get is-active equipment)
            (>= (get available-quantity equipment) quantity)
            (not (is-eq (get condition equipment) CONDITION-MAINTENANCE))
        )
        false
    )
)

(define-private (calculate-rental-cost (equipment-id uint) (quantity uint) (duration uint))
    (match (map-get? equipment-inventory { equipment-id: equipment-id })
        equipment (* (* (get rental-rate equipment) quantity) duration)
        u0
    )
)

(define-private (calculate-deposit (total-cost uint))
    (/ (* total-cost (var-get rental-deposit-rate)) u100)
)

(define-private (needs-maintenance (equipment-id uint))
    (match (map-get? equipment-inventory { equipment-id: equipment-id })
        equipment 
        (let (
            (last-maintenance (get last-maintenance equipment))
            (maintenance-interval (get maintenance-interval equipment))
            (threshold (var-get maintenance-warning-threshold))
        )
            (>= (- block-height last-maintenance) (- maintenance-interval threshold))
        )
        false
    )
)

(define-private (update-equipment-availability (equipment-id uint) (quantity-change int))
    (match (map-get? equipment-inventory { equipment-id: equipment-id })
        equipment 
        (let (
            (current-available (get available-quantity equipment))
            (new-available (if (>= quantity-change 0)
                            (+ current-available (to-uint quantity-change))
                            (- current-available (to-uint (- 0 quantity-change)))))
        )
            (map-set equipment-inventory
                { equipment-id: equipment-id }
                (merge equipment { available-quantity: new-available })
            )
            true
        )
        false
    )
)

;; Public functions

;; Add new equipment to inventory
(define-public (add-equipment (name (string-ascii 50)) (category (string-ascii 30)) (quantity uint) (rental-rate uint) (maintenance-interval uint))
    (let (
        (equipment-id (var-get next-equipment-id))
    )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> quantity u0) ERR-INVALID-QUANTITY)
        (asserts! (> rental-rate u0) ERR-INVALID-QUANTITY)
        
        (map-set equipment-inventory
            { equipment-id: equipment-id }
            {
                name: name,
                category: category,
                total-quantity: quantity,
                available-quantity: quantity,
                rental-rate: rental-rate,
                condition: CONDITION-NEW,
                last-maintenance: block-height,
                maintenance-interval: maintenance-interval,
                is-active: true
            }
        )
        
        (var-set next-equipment-id (+ equipment-id u1))
        (ok equipment-id)
    )
)

;; Rent equipment
(define-public (rent-equipment (equipment-id uint) (quantity uint) (duration uint))
    (let (
        (rental-id (var-get next-rental-id))
        (total-cost (calculate-rental-cost equipment-id quantity duration))
        (deposit (calculate-deposit total-cost))
    )
        ;; Validate rental request
        (asserts! (> quantity u0) ERR-INVALID-QUANTITY)
        (asserts! (> duration u0) ERR-INVALID-DURATION)
        (asserts! (is-equipment-available equipment-id quantity) ERR-EQUIPMENT-UNAVAILABLE)
        
        ;; Create rental record
        (map-set equipment-rentals
            { rental-id: rental-id }
            {
                equipment-id: equipment-id,
                renter: tx-sender,
                quantity: quantity,
                rental-start: block-height,
                rental-duration: duration,
                rental-rate: (get rental-rate (unwrap! (map-get? equipment-inventory { equipment-id: equipment-id }) ERR-EQUIPMENT-NOT-FOUND)),
                total-cost: total-cost,
                status: "active",
                deposit: deposit,
                created-at: block-height
            }
        )
        
        ;; Update equipment availability
        (update-equipment-availability equipment-id (- 0 (to-int quantity)))
        
        (var-set next-rental-id (+ rental-id u1))
        (ok rental-id)
    )
)

;; Return equipment
(define-public (return-equipment (rental-id uint) (condition uint) (damage-report (optional (string-ascii 200))))
    (let (
        (rental-data (unwrap! (map-get? equipment-rentals { rental-id: rental-id }) ERR-RENTAL-NOT-FOUND))
        (usage-id (var-get next-usage-id))
    )
        ;; Validate return
        (asserts! (is-eq tx-sender (get renter rental-data)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status rental-data) "active") ERR-EQUIPMENT-ALREADY-RETURNED)
        (asserts! (<= condition u4) ERR-INVALID-CONDITION)
        
        ;; Update rental status
        (map-set equipment-rentals
            { rental-id: rental-id }
            (merge rental-data { status: "returned" })
        )
        
        ;; Record usage history
        (map-set equipment-usage-history
            { usage-id: usage-id }
            {
                equipment-id: (get equipment-id rental-data),
                user: tx-sender,
                usage-date: block-height,
                duration: (get rental-duration rental-data),
                condition-before: CONDITION-GOOD,
                condition-after: condition,
                damage-report: damage-report
            }
        )
        
        ;; Return equipment to available inventory
        (update-equipment-availability (get equipment-id rental-data) (to-int (get quantity rental-data)))
        
        ;; Update equipment condition if damaged
        (if (< condition CONDITION-GOOD)
            (map-set equipment-inventory
                { equipment-id: (get equipment-id rental-data) }
                (merge 
                    (unwrap! (map-get? equipment-inventory { equipment-id: (get equipment-id rental-data) }) ERR-EQUIPMENT-NOT-FOUND)
                    { condition: condition }
                )
            )
            true
        )
        
        (var-set next-usage-id (+ usage-id u1))
        (ok (get deposit rental-data))
    )
)

;; Schedule equipment maintenance
(define-public (schedule-maintenance (equipment-id uint) (scheduled-date uint) (maintenance-type (string-ascii 30)) (estimated-duration uint) (cost uint))
    (let (
        (maintenance-id (var-get next-maintenance-id))
        (equipment-data (unwrap! (map-get? equipment-inventory { equipment-id: equipment-id }) ERR-EQUIPMENT-NOT-FOUND))
    )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> scheduled-date block-height) ERR-INVALID-DURATION)
        
        ;; Create maintenance record
        (map-set maintenance-schedule
            { maintenance-id: maintenance-id }
            {
                equipment-id: equipment-id,
                scheduled-date: scheduled-date,
                maintenance-type: maintenance-type,
                estimated-duration: estimated-duration,
                status: "scheduled",
                technician: none,
                cost: cost,
                notes: ""
            }
        )
        
        (var-set next-maintenance-id (+ maintenance-id u1))
        (ok maintenance-id)
    )
)

;; Start maintenance
(define-public (start-maintenance (maintenance-id uint) (technician principal))
    (let (
        (maintenance-data (unwrap! (map-get? maintenance-schedule { maintenance-id: maintenance-id }) ERR-RENTAL-NOT-FOUND))
        (equipment-id (get equipment-id maintenance-data))
    )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status maintenance-data) "scheduled") ERR-MAINTENANCE-IN-PROGRESS)
        
        ;; Update maintenance status
        (map-set maintenance-schedule
            { maintenance-id: maintenance-id }
            (merge maintenance-data { status: "in-progress", technician: (some technician) })
        )
        
        ;; Set equipment to maintenance mode
        (map-set equipment-inventory
            { equipment-id: equipment-id }
            (merge 
                (unwrap! (map-get? equipment-inventory { equipment-id: equipment-id }) ERR-EQUIPMENT-NOT-FOUND)
                { condition: CONDITION-MAINTENANCE, is-active: false }
            )
        )
        
        (ok true)
    )
)

;; Complete maintenance
(define-public (complete-maintenance (maintenance-id uint) (notes (string-ascii 200)))
    (let (
        (maintenance-data (unwrap! (map-get? maintenance-schedule { maintenance-id: maintenance-id }) ERR-RENTAL-NOT-FOUND))
        (equipment-id (get equipment-id maintenance-data))
        (equipment-data (unwrap! (map-get? equipment-inventory { equipment-id: equipment-id }) ERR-EQUIPMENT-NOT-FOUND))
    )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status maintenance-data) "in-progress") ERR-RENTAL-NOT-FOUND)
        
        ;; Update maintenance record
        (map-set maintenance-schedule
            { maintenance-id: maintenance-id }
            (merge maintenance-data { status: "completed", notes: notes })
        )
        
        ;; Restore equipment to service
        (map-set equipment-inventory
            { equipment-id: equipment-id }
            (merge equipment-data {
                condition: CONDITION-GOOD,
                is-active: true,
                last-maintenance: block-height
            })
        )
        
        (ok true)
    )
)

;; Update inventory quantity
(define-public (update-inventory (equipment-id uint) (new-total-quantity uint))
    (let (
        (equipment-data (unwrap! (map-get? equipment-inventory { equipment-id: equipment-id }) ERR-EQUIPMENT-NOT-FOUND))
        (current-available (get available-quantity equipment-data))
        (current-total (get total-quantity equipment-data))
        (rented-quantity (- current-total current-available))
        (new-available (- new-total-quantity rented-quantity))
    )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (>= new-total-quantity rented-quantity) ERR-INSUFFICIENT-INVENTORY)
        
        (map-set equipment-inventory
            { equipment-id: equipment-id }
            (merge equipment-data {
                total-quantity: new-total-quantity,
                available-quantity: new-available
            })
        )
        
        (ok true)
    )
)

;; Read-only functions

;; Check equipment status
(define-read-only (check-equipment-status (equipment-id uint))
    (map-get? equipment-inventory { equipment-id: equipment-id })
)

;; Get rental details
(define-read-only (get-rental-details (rental-id uint))
    (map-get? equipment-rentals { rental-id: rental-id })
)

;; Get maintenance schedule
(define-read-only (get-maintenance-info (maintenance-id uint))
    (map-get? maintenance-schedule { maintenance-id: maintenance-id })
)

;; Check if equipment needs maintenance
(define-read-only (check-maintenance-needed (equipment-id uint))
    (needs-maintenance equipment-id)
)

;; Get equipment usage history
(define-read-only (get-usage-history (usage-id uint))
    (map-get? equipment-usage-history { usage-id: usage-id })
)

;; Calculate rental cost
(define-read-only (get-rental-cost (equipment-id uint) (quantity uint) (duration uint))
    (calculate-rental-cost equipment-id quantity duration)
)

;; Get next IDs
(define-read-only (get-next-equipment-id)
    (var-get next-equipment-id)
)

(define-read-only (get-next-rental-id)
    (var-get next-rental-id)
)

(define-read-only (get-next-maintenance-id)
    (var-get next-maintenance-id)
)

;; Get rental deposit rate
(define-read-only (get-rental-deposit-rate)
    (var-get rental-deposit-rate)
)

;; Update rental deposit rate
(define-public (set-rental-deposit-rate (new-rate uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-rate u50) ERR-INVALID-QUANTITY)
        (var-set rental-deposit-rate new-rate)
        (ok true)
    )
)

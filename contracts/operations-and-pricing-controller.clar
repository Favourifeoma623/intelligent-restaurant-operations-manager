;; Operations and Pricing Controller
;; Manages staff scheduling, dynamic pricing, and operational efficiency

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-already-scheduled (err u203))
(define-constant err-unauthorized (err u204))

;; Data Variables
(define-data-var next-employee-id uint u1)
(define-data-var next-schedule-id uint u1)
(define-data-var next-pricing-rule-id uint u1)
(define-data-var next-menu-item-id uint u1)
(define-data-var base-price-multiplier uint u100)

;; Data Maps

;; Employee management
(define-map employees
  { employee-id: uint }
  {
    name: (string-ascii 64),
    role: (string-ascii 32),
    hourly-rate: uint,
    availability-days: (list 7 uint),
    performance-rating: uint,
    active: bool
  }
)

;; Staff scheduling
(define-map schedules
  { schedule-id: uint }
  {
    employee-id: uint,
    shift-date: uint,
    shift-start: uint,
    shift-end: uint,
    position: (string-ascii 32),
    predicted-demand: uint
  }
)

;; Dynamic pricing rules
(define-map pricing-rules
  { rule-id: uint }
  {
    time-slot: uint,
    day-type: (string-ascii 20),
    demand-level: uint,
    price-multiplier: uint,
    active: bool
  }
)

;; Menu items
(define-map menu-items
  { item-id: uint }
  {
    name: (string-ascii 64),
    base-price: uint,
    current-price: uint,
    category: (string-ascii 32),
    seasonal: bool,
    profit-margin: uint
  }
)

;; Kitchen efficiency metrics
(define-map kitchen-metrics
  { date: uint }
  {
    orders-completed: uint,
    average-prep-time: uint,
    peak-hour-capacity: uint,
    bottleneck-station: (string-ascii 32),
    efficiency-score: uint
  }
)

;; Revenue tracking by time period
(define-map revenue-periods
  { period-id: uint }
  {
    date: uint,
    time-slot: uint,
    revenue: uint,
    customer-count: uint,
    pricing-rule-used: uint
  }
)

;; Operational insights
(define-map operational-insights
  { insight-id: uint }
  {
    date: uint,
    insight-type: (string-ascii 32),
    description: (string-ascii 256),
    priority: uint,
    action-taken: bool
  }
)

;; Read-only functions

(define-read-only (get-employee (employee-id uint))
  (map-get? employees { employee-id: employee-id })
)

(define-read-only (get-schedule (schedule-id uint))
  (map-get? schedules { schedule-id: schedule-id })
)

(define-read-only (get-pricing-rule (rule-id uint))
  (map-get? pricing-rules { rule-id: rule-id })
)

(define-read-only (get-menu-item (item-id uint))
  (map-get? menu-items { item-id: item-id })
)

(define-read-only (get-kitchen-metrics (date uint))
  (map-get? kitchen-metrics { date: date })
)

(define-read-only (get-revenue-period (period-id uint))
  (map-get? revenue-periods { period-id: period-id })
)

(define-read-only (calculate-shift-cost (schedule-id uint))
  (let (
    (schedule (unwrap! (get-schedule schedule-id) err-not-found))
    (employee (unwrap! (get-employee (get employee-id schedule)) err-not-found))
    (hours (- (get shift-end schedule) (get shift-start schedule)))
  )
    (ok (* hours (get hourly-rate employee)))
  )
)

;; Public functions

;; Register new employee
(define-public (register-employee (name (string-ascii 64)) (role (string-ascii 32)) 
                                  (hourly-rate uint) (availability (list 7 uint)) (rating uint))
  (let (
    (employee-id (var-get next-employee-id))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= rating u100) err-invalid-input)
    (map-set employees
      { employee-id: employee-id }
      {
        name: name,
        role: role,
        hourly-rate: hourly-rate,
        availability-days: availability,
        performance-rating: rating,
        active: true
      }
    )
    (var-set next-employee-id (+ employee-id u1))
    (ok employee-id)
  )
)

;; Create staff schedule
(define-public (create-schedule (employee-id uint) (shift-date uint) (start-time uint) 
                                (end-time uint) (position (string-ascii 32)) (demand uint))
  (let (
    (schedule-id (var-get next-schedule-id))
    (employee (unwrap! (get-employee employee-id) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active employee) err-invalid-input)
    (asserts! (> end-time start-time) err-invalid-input)
    (map-set schedules
      { schedule-id: schedule-id }
      {
        employee-id: employee-id,
        shift-date: shift-date,
        shift-start: start-time,
        shift-end: end-time,
        position: position,
        predicted-demand: demand
      }
    )
    (var-set next-schedule-id (+ schedule-id u1))
    (ok schedule-id)
  )
)

;; Add dynamic pricing rule
(define-public (add-pricing-rule (time-slot uint) (day-type (string-ascii 20)) 
                                 (demand-level uint) (multiplier uint))
  (let (
    (rule-id (var-get next-pricing-rule-id))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> multiplier u0) err-invalid-input)
    (map-set pricing-rules
      { rule-id: rule-id }
      {
        time-slot: time-slot,
        day-type: day-type,
        demand-level: demand-level,
        price-multiplier: multiplier,
        active: true
      }
    )
    (var-set next-pricing-rule-id (+ rule-id u1))
    (ok rule-id)
  )
)

;; Add menu item
(define-public (add-menu-item (name (string-ascii 64)) (base-price uint) 
                              (category (string-ascii 32)) (seasonal bool) (margin uint))
  (let (
    (item-id (var-get next-menu-item-id))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> base-price u0) err-invalid-input)
    (map-set menu-items
      { item-id: item-id }
      {
        name: name,
        base-price: base-price,
        current-price: base-price,
        category: category,
        seasonal: seasonal,
        profit-margin: margin
      }
    )
    (var-set next-menu-item-id (+ item-id u1))
    (ok item-id)
  )
)

;; Update menu item price based on pricing rule
(define-public (apply-dynamic-pricing (item-id uint) (rule-id uint))
  (let (
    (item (unwrap! (get-menu-item item-id) err-not-found))
    (rule (unwrap! (get-pricing-rule rule-id) err-not-found))
    (new-price (/ (* (get base-price item) (get price-multiplier rule)) u100))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active rule) err-invalid-input)
    (map-set menu-items
      { item-id: item-id }
      (merge item { current-price: new-price })
    )
    (ok new-price)
  )
)

;; Record kitchen efficiency metrics
(define-public (record-kitchen-metrics (date uint) (orders uint) (avg-prep uint) 
                                       (peak-capacity uint) (bottleneck (string-ascii 32)) (efficiency uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= efficiency u100) err-invalid-input)
    (map-set kitchen-metrics
      { date: date }
      {
        orders-completed: orders,
        average-prep-time: avg-prep,
        peak-hour-capacity: peak-capacity,
        bottleneck-station: bottleneck,
        efficiency-score: efficiency
      }
    )
    (ok true)
  )
)

;; Track revenue by period
(define-public (record-revenue-period (period-id uint) (date uint) (time-slot uint) 
                                      (revenue uint) (customers uint) (rule-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set revenue-periods
      { period-id: period-id }
      {
        date: date,
        time-slot: time-slot,
        revenue: revenue,
        customer-count: customers,
        pricing-rule-used: rule-id
      }
    )
    (ok true)
  )
)

;; Update employee performance rating
(define-public (update-employee-rating (employee-id uint) (new-rating uint))
  (let (
    (employee (unwrap! (get-employee employee-id) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-rating u100) err-invalid-input)
    (map-set employees
      { employee-id: employee-id }
      (merge employee { performance-rating: new-rating })
    )
    (ok true)
  )
)

;; Deactivate employee
(define-public (deactivate-employee (employee-id uint))
  (let (
    (employee (unwrap! (get-employee employee-id) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set employees
      { employee-id: employee-id }
      (merge employee { active: false })
    )
    (ok true)
  )
)

;; Deactivate pricing rule
(define-public (deactivate-pricing-rule (rule-id uint))
  (let (
    (rule (unwrap! (get-pricing-rule rule-id) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set pricing-rules
      { rule-id: rule-id }
      (merge rule { active: false })
    )
    (ok true)
  )
)

;; Log operational insight
(define-public (log-insight (insight-id uint) (date uint) (insight-type (string-ascii 32)) 
                            (description (string-ascii 256)) (priority uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= priority u10) err-invalid-input)
    (map-set operational-insights
      { insight-id: insight-id }
      {
        date: date,
        insight-type: insight-type,
        description: description,
        priority: priority,
        action-taken: false
      }
    )
    (ok true)
  )
)

;; Mark insight as actioned
(define-public (mark-insight-actioned (insight-id uint))
  (let (
    (insight (unwrap! (map-get? operational-insights { insight-id: insight-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set operational-insights
      { insight-id: insight-id }
      (merge insight { action-taken: true })
    )
    (ok true)
  )
)


;; title: operations-and-pricing-controller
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


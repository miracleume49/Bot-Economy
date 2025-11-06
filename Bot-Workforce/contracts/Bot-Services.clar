;; Autonomous Robotics Service Marketplace Smart Contract
;; A decentralized platform enabling trustless peer-to-peer robotics service transactions
;; through blockchain-based escrow, reputation tracking, and automated payment settlement.
;; Supports multiple service categories with transparent fee structures and complete lifecycle management.

;; Transaction validation and access control error codes
(define-constant ERR-INVALID-PARAMETERS (err u4000))
(define-constant ERR-UNAUTHORIZED-ACCESS (err u4001))
(define-constant ERR-PROVIDER-ALREADY-EXISTS (err u4002))
(define-constant ERR-INSUFFICIENT-FUNDS (err u4003))
(define-constant ERR-RESOURCE-NOT-FOUND (err u4004))
(define-constant ERR-SERVICE-UNAVAILABLE (err u4005))
(define-constant ERR-BOOKING-NOT-ACTIVE (err u4006))
(define-constant ERR-INVALID-STATE-TRANSITION (err u4007))
(define-constant ERR-OPERATION-ALREADY-COMPLETED (err u4008))
(define-constant ERR-RATING-OUT-OF-BOUNDS (err u4009))

;; Platform governance and configuration
(define-constant platform-administrator tx-sender)
(define-constant commission-rate-basis-points u250) ;; 2.5% commission (250/10000)

;; Robotics service category identifiers
(define-constant service-type-household u100)
(define-constant service-type-logistics u200)
(define-constant service-type-security u300)
(define-constant service-type-maintenance u400)
(define-constant service-type-entertainment u500)

;; Booking transaction lifecycle states
(define-constant booking-state-pending u10)
(define-constant booking-state-confirmed u20)
(define-constant booking-state-active u30)
(define-constant booking-state-finished u40)
(define-constant booking-state-cancelled u50)
(define-constant booking-state-disputed u60)

;; Global state counters for unique identifier generation
(define-data-var service-identifier-counter uint u1000)
(define-data-var booking-identifier-counter uint u2000)
(define-data-var accumulated-platform-revenue uint u0)

;; Service provider profile registry with comprehensive business metrics
(define-map robotics-service-providers
  principal
  {
    company-name: (string-ascii 50),
    business-description: (string-ascii 200),
    currently-active: bool,
    cumulative-revenue: uint,
    published-services: uint,
    aggregate-reputation: uint,
    total-customer-reviews: uint,
    registration-block: uint
  }
)

;; Marketplace service offering catalog with detailed specifications
(define-map marketplace-service-catalog
  uint
  {
    service-provider: principal,
    service-title: (string-ascii 100),
    service-details: (string-ascii 300),
    service-category: uint,
    rate-per-hour: uint,
    currently-available: bool,
    publication-block: uint,
    successful-completions: uint,
    total-rating-points: uint,
    customer-review-count: uint
  }
)

;; Customer booking records with comprehensive transaction history
(define-map service-booking-records
  uint
  {
    referenced-service: uint,
    booking-customer: principal,
    assigned-provider: principal,
    scheduled-start-block: uint,
    service-duration-hours: uint,
    total-payment-amount: uint,
    platform-commission: uint,
    current-booking-state: uint,
    booking-creation-block: uint,
    completion-block: (optional uint),
    customer-satisfaction-rating: (optional uint),
    provider-customer-rating: (optional uint)
  }
)

;; Secure payment escrow vault for transaction protection
(define-map booking-escrow-vault
  uint
  uint
)

;; Provider activity tracking for analytics and verification
(define-map provider-published-service-count
  principal
  uint
)

;; Verifies transaction sender has administrative privileges
(define-private (verify-administrative-access)
  (is-eq tx-sender platform-administrator)
)

;; Computes platform commission based on total transaction value
(define-private (compute-commission-amount (transaction-total uint))
  (/ (* transaction-total commission-rate-basis-points) u10000)
)

;; Generates next available service identifier and updates counter
(define-private (generate-service-identifier)
  (let ((current-identifier (var-get service-identifier-counter)))
    (var-set service-identifier-counter (+ current-identifier u1))
    current-identifier
  )
)

;; Generates next available booking identifier and updates counter
(define-private (generate-booking-identifier)
  (let ((current-identifier (var-get booking-identifier-counter)))
    (var-set booking-identifier-counter (+ current-identifier u1))
    current-identifier
  )
)

;; Validates service category against platform-supported types
(define-private (validate-service-category (category-code uint))
  (or (is-eq category-code service-type-household)
      (is-eq category-code service-type-logistics)
      (is-eq category-code service-type-security)
      (is-eq category-code service-type-maintenance)
      (is-eq category-code service-type-entertainment))
)

;; Validates customer or provider rating is within acceptable range
(define-private (validate-rating-value (rating-value uint))
  (and (>= rating-value u1) (<= rating-value u5))
)

;; Validates string input contains actual content
(define-private (validate-non-empty-text (input-text (string-ascii 300)))
  (> (len input-text) u0)
)

;; Registers new robotics service provider in the marketplace
;; Provider must supply business name and service description
;; Prevents duplicate registrations from same principal address
(define-public (register-as-service-provider 
  (business-name (string-ascii 50)) 
  (service-description (string-ascii 200)))
  (let ((provider-principal tx-sender))
    (asserts! (is-none (map-get? robotics-service-providers provider-principal)) 
              ERR-PROVIDER-ALREADY-EXISTS)
    (asserts! (validate-non-empty-text business-name) ERR-INVALID-PARAMETERS)
    (asserts! (validate-non-empty-text service-description) ERR-INVALID-PARAMETERS)
    
    (ok (map-set robotics-service-providers provider-principal {
      company-name: business-name,
      business-description: service-description,
      currently-active: true,
      cumulative-revenue: u0,
      published-services: u0,
      aggregate-reputation: u0,
      total-customer-reviews: u0,
      registration-block: block-height
    }))
  )
)

;; Updates existing provider business profile and availability status
;; Only callable by registered provider for their own account
(define-public (modify-provider-profile 
  (updated-name (string-ascii 50)) 
  (updated-description (string-ascii 200)) 
  (active-status bool))
  (let ((existing-provider-data (unwrap! (map-get? robotics-service-providers tx-sender) 
                                ERR-RESOURCE-NOT-FOUND)))
    (asserts! (validate-non-empty-text updated-name) ERR-INVALID-PARAMETERS)
    (asserts! (validate-non-empty-text updated-description) ERR-INVALID-PARAMETERS)
    
    (ok (map-set robotics-service-providers tx-sender 
                 (merge existing-provider-data {
                   company-name: updated-name,
                   business-description: updated-description,
                   currently-active: active-status
                 })))
  )
)

;; Publishes new robotics service listing in marketplace catalog
;; Validates provider registration and activity status before creation
;; Automatically increments provider's published service counter
(define-public (publish-service-offering 
  (service-title (string-ascii 100)) 
  (service-description (string-ascii 300)) 
  (category-type uint) 
  (hourly-rate uint))
  (let (
    (new-service-id (generate-service-identifier))
    (provider-principal tx-sender)
    (provider-profile (unwrap! (map-get? robotics-service-providers provider-principal) 
                            ERR-RESOURCE-NOT-FOUND))
    (current-service-count (default-to u0 (map-get? provider-published-service-count provider-principal)))
  )
    (asserts! (get currently-active provider-profile) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-non-empty-text service-title) ERR-INVALID-PARAMETERS)
    (asserts! (validate-non-empty-text service-description) ERR-INVALID-PARAMETERS)
    (asserts! (> hourly-rate u0) ERR-INVALID-PARAMETERS)
    (asserts! (validate-service-category category-type) ERR-INVALID-PARAMETERS)
    
    (map-set marketplace-service-catalog new-service-id {
      service-provider: provider-principal,
      service-title: service-title,
      service-details: service-description,
      service-category: category-type,
      rate-per-hour: hourly-rate,
      currently-available: true,
      publication-block: block-height,
      successful-completions: u0,
      total-rating-points: u0,
      customer-review-count: u0
    })
    
    (map-set provider-published-service-count provider-principal (+ current-service-count u1))
    
    (map-set robotics-service-providers provider-principal 
             (merge provider-profile {
               published-services: (+ (get published-services provider-profile) u1)
             }))
    
    (ok new-service-id)
  )
)

;; Modifies existing service listing parameters and availability
;; Only service owner can update their published offerings
(define-public (modify-service-listing 
  (service-identifier uint) 
  (updated-title (string-ascii 100)) 
  (updated-description (string-ascii 300)) 
  (updated-rate uint) 
  (availability-status bool))
  (let ((existing-service (unwrap! (map-get? marketplace-service-catalog service-identifier) 
                               ERR-RESOURCE-NOT-FOUND)))
    (asserts! (is-eq (get service-provider existing-service) tx-sender) 
              ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-non-empty-text updated-title) ERR-INVALID-PARAMETERS)
    (asserts! (validate-non-empty-text updated-description) ERR-INVALID-PARAMETERS)
    (asserts! (> updated-rate u0) ERR-INVALID-PARAMETERS)
    
    (ok (map-set marketplace-service-catalog service-identifier 
                 (merge existing-service {
                   service-title: updated-title,
                   service-details: updated-description,
                   rate-per-hour: updated-rate,
                   currently-available: availability-status
                 })))
  )
)

;; Creates customer booking request with automatic escrow funding
;; Transfers full payment from customer to contract escrow vault
;; Validates service availability and prevents self-booking
(define-public (create-service-booking 
  (service-identifier uint) 
  (scheduled-start-block uint) 
  (duration-in-hours uint))
  (let (
    (target-service (unwrap! (map-get? marketplace-service-catalog service-identifier) 
                           ERR-RESOURCE-NOT-FOUND))
    (new-booking-id (generate-booking-identifier))
    (customer-principal tx-sender)
    (provider-principal (get service-provider target-service))
    (calculated-total (* (get rate-per-hour target-service) duration-in-hours))
    (calculated-commission (compute-commission-amount calculated-total))
  )
    (asserts! (get currently-available target-service) ERR-SERVICE-UNAVAILABLE)
    (asserts! (not (is-eq customer-principal provider-principal)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> duration-in-hours u0) ERR-INVALID-PARAMETERS)
    (asserts! (> scheduled-start-block block-height) ERR-INVALID-PARAMETERS)
    
    (try! (stx-transfer? calculated-total customer-principal (as-contract tx-sender)))
    
    (map-set service-booking-records new-booking-id {
      referenced-service: service-identifier,
      booking-customer: customer-principal,
      assigned-provider: provider-principal,
      scheduled-start-block: scheduled-start-block,
      service-duration-hours: duration-in-hours,
      total-payment-amount: calculated-total,
      platform-commission: calculated-commission,
      current-booking-state: booking-state-pending,
      booking-creation-block: block-height,
      completion-block: none,
      customer-satisfaction-rating: none,
      provider-customer-rating: none
    })
    
    (map-set booking-escrow-vault new-booking-id calculated-total)
    
    (map-set marketplace-service-catalog service-identifier 
             (merge target-service {
               successful-completions: (+ (get successful-completions target-service) u1)
             }))
    
    (ok new-booking-id)
  )
)

;; Provider confirms acceptance of pending booking request
;; Transitions booking from pending to confirmed state
(define-public (confirm-booking-acceptance (booking-identifier uint))
  (let ((booking-details (unwrap! (map-get? service-booking-records booking-identifier) 
                               ERR-RESOURCE-NOT-FOUND)))
    (asserts! (is-eq (get assigned-provider booking-details) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get current-booking-state booking-details) booking-state-pending) 
              ERR-INVALID-STATE-TRANSITION)
    
    (ok (map-set service-booking-records booking-identifier 
                 (merge booking-details {
                   current-booking-state: booking-state-confirmed
                 })))
  )
)

;; Provider initiates service execution at scheduled time
;; Validates current block meets or exceeds scheduled start
(define-public (initiate-service-execution (booking-identifier uint))
  (let ((booking-details (unwrap! (map-get? service-booking-records booking-identifier) 
                               ERR-RESOURCE-NOT-FOUND)))
    (asserts! (is-eq (get assigned-provider booking-details) tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get current-booking-state booking-details) booking-state-confirmed) 
              ERR-INVALID-STATE-TRANSITION)
    (asserts! (>= block-height (get scheduled-start-block booking-details)) ERR-UNAUTHORIZED-ACCESS)
    
    (ok (map-set service-booking-records booking-identifier 
                 (merge booking-details {
                   current-booking-state: booking-state-active
                 })))
  )
)

;; Provider marks service completion and triggers escrow release
;; Distributes payment to provider after deducting platform commission
;; Updates provider earnings and removes escrow hold
(define-public (finalize-service-completion (booking-identifier uint))
  (let (
    (booking-details (unwrap! (map-get? service-booking-records booking-identifier) 
                           ERR-RESOURCE-NOT-FOUND))
    (escrowed-payment (unwrap! (map-get? booking-escrow-vault booking-identifier) 
                            ERR-RESOURCE-NOT-FOUND))
    (provider-principal (get assigned-provider booking-details))
    (commission-amount (get platform-commission booking-details))
    (provider-net-payment (- escrowed-payment commission-amount))
    (provider-account (unwrap! (map-get? robotics-service-providers provider-principal) 
                               ERR-RESOURCE-NOT-FOUND))
  )
    (asserts! (is-eq provider-principal tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq (get current-booking-state booking-details) booking-state-active) 
              ERR-INVALID-STATE-TRANSITION)
    
    (try! (as-contract (stx-transfer? provider-net-payment tx-sender provider-principal)))
    
    (var-set accumulated-platform-revenue 
             (+ (var-get accumulated-platform-revenue) commission-amount))
    
    (map-set service-booking-records booking-identifier 
             (merge booking-details {
               current-booking-state: booking-state-finished,
               completion-block: (some block-height)
             }))
    
    (map-delete booking-escrow-vault booking-identifier)
    
    (map-set robotics-service-providers provider-principal 
             (merge provider-account {
               cumulative-revenue: (+ (get cumulative-revenue provider-account) provider-net-payment)
             }))
    
    (ok true)
  )
)

;; Cancels booking and processes full refund to customer
;; Available only before service execution begins
;; Callable by either customer or provider
(define-public (cancel-service-booking (booking-identifier uint))
  (let (
    (booking-details (unwrap! (map-get? service-booking-records booking-identifier) 
                           ERR-RESOURCE-NOT-FOUND))
    (requesting-principal tx-sender)
    (customer-principal (get booking-customer booking-details))
    (provider-principal (get assigned-provider booking-details))
    (booking-status (get current-booking-state booking-details))
    (refund-payment (unwrap! (map-get? booking-escrow-vault booking-identifier) 
                            ERR-RESOURCE-NOT-FOUND))
  )
    (asserts! (> booking-identifier u0) ERR-INVALID-PARAMETERS)
    
    (asserts! (or (is-eq requesting-principal customer-principal) 
                  (is-eq requesting-principal provider-principal)) ERR-UNAUTHORIZED-ACCESS)
    
    (asserts! (or (is-eq booking-status booking-state-pending) 
                  (is-eq booking-status booking-state-confirmed)) ERR-INVALID-STATE-TRANSITION)
    
    (try! (as-contract (stx-transfer? refund-payment tx-sender customer-principal)))
    
    (map-set service-booking-records booking-identifier 
             (merge booking-details {
               current-booking-state: booking-state-cancelled
             }))
    
    (map-delete booking-escrow-vault booking-identifier)
    
    (ok true)
  )
)

;; Records customer or provider satisfaction rating after completion
;; Supports bidirectional rating system for trust building
;; Updates service and provider reputation scores
(define-public (record-satisfaction-rating 
  (booking-identifier uint) 
  (satisfaction-score uint) 
  (rating-from-customer bool))
  (let (
    (booking-details (unwrap! (map-get? service-booking-records booking-identifier) 
                           ERR-RESOURCE-NOT-FOUND))
    (referenced-service-id (get referenced-service booking-details))
    (service-details (unwrap! (map-get? marketplace-service-catalog referenced-service-id) 
                           ERR-RESOURCE-NOT-FOUND))
    (provider-principal (get assigned-provider booking-details))
    (provider-account (unwrap! (map-get? robotics-service-providers provider-principal) 
                               ERR-RESOURCE-NOT-FOUND))
  )
    (asserts! (is-eq (get current-booking-state booking-details) booking-state-finished) 
              ERR-INVALID-STATE-TRANSITION)
    (asserts! (validate-rating-value satisfaction-score) ERR-RATING-OUT-OF-BOUNDS)
    
    (if rating-from-customer
      (begin
        (asserts! (is-eq (get booking-customer booking-details) tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-none (get customer-satisfaction-rating booking-details)) ERR-OPERATION-ALREADY-COMPLETED)
        
        (map-set service-booking-records booking-identifier 
                 (merge booking-details {
                   customer-satisfaction-rating: (some satisfaction-score)
                 }))
        
        (map-set marketplace-service-catalog referenced-service-id 
                 (merge service-details {
                   total-rating-points: (+ (get total-rating-points service-details) satisfaction-score),
                   customer-review-count: (+ (get customer-review-count service-details) u1)
                 }))
        
        (map-set robotics-service-providers provider-principal 
                 (merge provider-account {
                   aggregate-reputation: (+ (get aggregate-reputation provider-account) satisfaction-score),
                   total-customer-reviews: (+ (get total-customer-reviews provider-account) u1)
                 }))
      )
      (begin
        (asserts! (is-eq provider-principal tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-none (get provider-customer-rating booking-details)) ERR-OPERATION-ALREADY-COMPLETED)
        
        (map-set service-booking-records booking-identifier 
                 (merge booking-details {
                   provider-customer-rating: (some satisfaction-score)
                 }))
      )
    )
    
    (ok true)
  )
)

;; Withdraws accumulated platform commission revenue
;; Restricted to platform administrator only
;; Validates sufficient balance before transfer
(define-public (withdraw-platform-revenue (withdrawal-amount uint))
  (begin
    (asserts! (verify-administrative-access) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= withdrawal-amount (var-get accumulated-platform-revenue)) 
              ERR-INSUFFICIENT-FUNDS)
    
    (try! (as-contract (stx-transfer? withdrawal-amount tx-sender platform-administrator)))
    (var-set accumulated-platform-revenue 
             (- (var-get accumulated-platform-revenue) withdrawal-amount))
    
    (ok true)
  )
)

;; Retrieves complete provider profile with all metrics
(define-read-only (fetch-provider-profile (provider-address principal))
  (map-get? robotics-service-providers provider-address)
)

;; Retrieves complete service listing with all details
(define-read-only (fetch-service-details (service-identifier uint))
  (map-get? marketplace-service-catalog service-identifier)
)

;; Retrieves complete booking record with transaction history
(define-read-only (fetch-booking-details (booking-identifier uint))
  (map-get? service-booking-records booking-identifier)
)

;; Calculates provider's average reputation score from all reviews
(define-read-only (calculate-provider-average-rating (provider-address principal))
  (match (map-get? robotics-service-providers provider-address)
    provider-data
      (if (> (get total-customer-reviews provider-data) u0)
        (some (/ (get aggregate-reputation provider-data) 
                 (get total-customer-reviews provider-data)))
        none
      )
    none
  )
)

;; Calculates service's average customer satisfaction score
(define-read-only (calculate-service-average-rating (service-identifier uint))
  (match (map-get? marketplace-service-catalog service-identifier)
    service-data
      (if (> (get customer-review-count service-data) u0)
        (some (/ (get total-rating-points service-data) 
                 (get customer-review-count service-data)))
        none
      )
    none
  )
)

;; Returns current accumulated platform commission balance
(define-read-only (fetch-platform-revenue-balance)
  (var-get accumulated-platform-revenue)
)

;; Returns escrowed payment amount for specific booking
(define-read-only (fetch-booking-escrow-balance (booking-identifier uint))
  (map-get? booking-escrow-vault booking-identifier)
)

;; Returns total count of services published by provider
(define-read-only (fetch-provider-service-count (provider-address principal))
  (default-to u0 (map-get? provider-published-service-count provider-address))
)

;; Verifies if principal has completed provider registration
(define-read-only (verify-provider-registration (provider-address principal))
  (is-some (map-get? robotics-service-providers provider-address))
)

;; Returns comprehensive platform statistics and configuration
(define-read-only (fetch-platform-statistics)
  {
    accumulated-revenue: (var-get accumulated-platform-revenue),
    next-service-identifier: (var-get service-identifier-counter),
    next-booking-identifier: (var-get booking-identifier-counter),
    commission-rate: commission-rate-basis-points
  }
)
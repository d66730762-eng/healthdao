;; Clinic Registry Contract for HealthDAO
;; Manages healthcare clinic registration and verification

;; Constants
(define-constant CONTRACT_ADMIN tx-sender)
(define-constant ERR_ADMIN_ONLY (err u300))
(define-constant ERR_CLINIC_EXISTS (err u301))
(define-constant ERR_CLINIC_NOT_FOUND (err u302))
(define-constant ERR_CLINIC_NOT_VERIFIED (err u303))
(define-constant ERR_CLINIC_ALREADY_VERIFIED (err u304))
(define-constant ERR_CLINIC_DEACTIVATED (err u305))
(define-constant ERR_INVALID_INPUT (err u306))
(define-constant ERR_UNAUTHORIZED (err u307))

;; Data Variables
(define-data-var next-clinic-id uint u1)
(define-data-var total-clinics uint u0)
(define-data-var total-verified-clinics uint u0)
(define-data-var total-active-clinics uint u0)

;; Clinic status constants
(define-constant STATUS_PENDING "pending")
(define-constant STATUS_VERIFIED "verified")
(define-constant STATUS_REJECTED "rejected")
(define-constant STATUS_DEACTIVATED "deactivated")

;; Clinic data structure
(define-map clinics
  { clinic-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    location: (string-ascii 150),
    contact-info: (string-ascii 100),
    specialties: (string-ascii 200),
    license-number: (string-ascii 50),
    status: (string-ascii 20),
    registration-block: uint,
    verification-block: (optional uint),
    verifier: (optional principal),
    total-funding-received: uint,
    active-proposals: uint
  }
)

;; Clinic owner to clinic ID mapping
(define-map clinic-owners
  { owner: principal }
  { clinic-id: uint }
)

;; Clinic verification history
(define-map verification-history
  { clinic-id: uint, block: uint }
  {
    action: (string-ascii 20),
    verifier: principal,
    notes: (string-ascii 300)
  }
)

;; Admin list
(define-map admins
  { admin: principal }
  { active: bool, added-at-block: uint }
)

;; Register a new clinic
(define-public (register-clinic 
  (name (string-ascii 100)) 
  (location (string-ascii 150))
  (contact-info (string-ascii 100))
  (specialties (string-ascii 200))
  (license-number (string-ascii 50))
)
  (let
    (
      (clinic-id (var-get next-clinic-id))
    )
    ;; Validate inputs
    (asserts! (> (len name) u0) ERR_INVALID_INPUT)
    (asserts! (> (len location) u0) ERR_INVALID_INPUT)
    (asserts! (> (len license-number) u0) ERR_INVALID_INPUT)
    
    ;; Check if caller already owns a clinic
    (asserts! (is-none (map-get? clinic-owners { owner: tx-sender })) ERR_CLINIC_EXISTS)
    
    ;; Create clinic record
    (map-set clinics
      { clinic-id: clinic-id }
      {
        owner: tx-sender,
        name: name,
        location: location,
        contact-info: contact-info,
        specialties: specialties,
        license-number: license-number,
        status: STATUS_PENDING,
        registration-block: stacks-block-height,
        verification-block: none,
        verifier: none,
        total-funding-received: u0,
        active-proposals: u0
      }
    )
    
    ;; Map owner to clinic ID
    (map-set clinic-owners { owner: tx-sender } { clinic-id: clinic-id })
    
    ;; Update counters
    (var-set next-clinic-id (+ clinic-id u1))
    (var-set total-clinics (+ (var-get total-clinics) u1))
    (var-set total-active-clinics (+ (var-get total-active-clinics) u1))
    
    (print { event: "clinic-registered", clinic-id: clinic-id, owner: tx-sender, name: name })
    (ok clinic-id)
  )
)

;; Verify a clinic (admin only)
(define-public (verify-clinic (clinic-id uint) (notes (string-ascii 300)))
  (let
    (
      (clinic (unwrap! (map-get? clinics { clinic-id: clinic-id }) ERR_CLINIC_NOT_FOUND))
    )
    ;; Check admin privileges
    (asserts! (or (is-eq tx-sender CONTRACT_ADMIN) (is-admin tx-sender)) ERR_ADMIN_ONLY)
    
    ;; Check current status
    (asserts! (is-eq (get status clinic) STATUS_PENDING) ERR_CLINIC_ALREADY_VERIFIED)
    
    ;; Update clinic status
    (map-set clinics
      { clinic-id: clinic-id }
      (merge clinic {
        status: STATUS_VERIFIED,
        verification-block: (some stacks-block-height),
        verifier: (some tx-sender)
      })
    )
    
    ;; Record verification history
    (map-set verification-history
      { clinic-id: clinic-id, block: stacks-block-height }
      {
        action: "verified",
        verifier: tx-sender,
        notes: notes
      }
    )
    
    ;; Update verified clinics counter
    (var-set total-verified-clinics (+ (var-get total-verified-clinics) u1))
    
    (print { event: "clinic-verified", clinic-id: clinic-id, verifier: tx-sender })
    (ok true)
  )
)

;; Reject a clinic application (admin only)
(define-public (reject-clinic (clinic-id uint) (reason (string-ascii 300)))
  (let
    (
      (clinic (unwrap! (map-get? clinics { clinic-id: clinic-id }) ERR_CLINIC_NOT_FOUND))
    )
    ;; Check admin privileges
    (asserts! (or (is-eq tx-sender CONTRACT_ADMIN) (is-admin tx-sender)) ERR_ADMIN_ONLY)
    
    ;; Check current status
    (asserts! (is-eq (get status clinic) STATUS_PENDING) ERR_CLINIC_ALREADY_VERIFIED)
    
    ;; Update clinic status
    (map-set clinics
      { clinic-id: clinic-id }
      (merge clinic {
        status: STATUS_REJECTED,
        verifier: (some tx-sender)
      })
    )
    
    ;; Record rejection history
    (map-set verification-history
      { clinic-id: clinic-id, block: stacks-block-height }
      {
        action: "rejected",
        verifier: tx-sender,
        notes: reason
      }
    )
    
    ;; Update active clinics counter
    (var-set total-active-clinics (- (var-get total-active-clinics) u1))
    
    (print { event: "clinic-rejected", clinic-id: clinic-id, verifier: tx-sender, reason: reason })
    (ok true)
  )
)

;; Update clinic information (clinic owner only)
(define-public (update-clinic-info 
  (clinic-id uint)
  (contact-info (string-ascii 100))
  (specialties (string-ascii 200))
)
  (let
    (
      (clinic (unwrap! (map-get? clinics { clinic-id: clinic-id }) ERR_CLINIC_NOT_FOUND))
    )
    ;; Check ownership
    (asserts! (is-eq (get owner clinic) tx-sender) ERR_UNAUTHORIZED)
    
    ;; Check clinic is not deactivated
    (asserts! (not (is-eq (get status clinic) STATUS_DEACTIVATED)) ERR_CLINIC_DEACTIVATED)
    
    ;; Validate inputs
    (asserts! (> (len contact-info) u0) ERR_INVALID_INPUT)
    
    ;; Update clinic information
    (map-set clinics
      { clinic-id: clinic-id }
      (merge clinic {
        contact-info: contact-info,
        specialties: specialties
      })
    )
    
    (print { event: "clinic-info-updated", clinic-id: clinic-id, owner: tx-sender })
    (ok true)
  )
)

;; Deactivate a clinic (admin only)
(define-public (deactivate-clinic (clinic-id uint) (reason (string-ascii 300)))
  (let
    (
      (clinic (unwrap! (map-get? clinics { clinic-id: clinic-id }) ERR_CLINIC_NOT_FOUND))
    )
    ;; Check admin privileges
    (asserts! (or (is-eq tx-sender CONTRACT_ADMIN) (is-admin tx-sender)) ERR_ADMIN_ONLY)
    
    ;; Check clinic is not already deactivated
    (asserts! (not (is-eq (get status clinic) STATUS_DEACTIVATED)) ERR_CLINIC_DEACTIVATED)
    
    ;; Update clinic status
    (map-set clinics
      { clinic-id: clinic-id }
      (merge clinic { status: STATUS_DEACTIVATED })
    )
    
    ;; Record deactivation history
    (map-set verification-history
      { clinic-id: clinic-id, block: stacks-block-height }
      {
        action: "deactivated",
        verifier: tx-sender,
        notes: reason
      }
    )
    
    ;; Update counters
    (var-set total-active-clinics (- (var-get total-active-clinics) u1))
    (if (is-eq (get status clinic) STATUS_VERIFIED)
      (var-set total-verified-clinics (- (var-get total-verified-clinics) u1))
      true
    )
    
    (print { event: "clinic-deactivated", clinic-id: clinic-id, reason: reason })
    (ok true)
  )
)

;; Add admin (contract admin only)
(define-public (add-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_ADMIN) ERR_ADMIN_ONLY)
    (map-set admins 
      { admin: new-admin } 
      { active: true, added-at-block: stacks-block-height }
    )
    (print { event: "admin-added", admin: new-admin })
    (ok true)
  )
)

;; Remove admin (contract admin only)
(define-public (remove-admin (admin principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_ADMIN) ERR_ADMIN_ONLY)
    (map-set admins 
      { admin: admin } 
      { active: false, added-at-block: u0 }
    )
    (print { event: "admin-removed", admin: admin })
    (ok true)
  )
)

;; Update clinic funding stats (called by health fund contract)
(define-public (update-funding-stats (clinic-id uint) (amount uint) (proposals-change int))
  (let
    (
      (clinic (unwrap! (map-get? clinics { clinic-id: clinic-id }) ERR_CLINIC_NOT_FOUND))
      (new-proposals (if (>= proposals-change 0)
        (+ (get active-proposals clinic) (to-uint proposals-change))
        (- (get active-proposals clinic) (to-uint (- proposals-change))))
      )
    )
    ;; This function should only be called by the health fund contract in a real implementation
    ;; For simplicity in this demo, we allow any caller
    
    (map-set clinics
      { clinic-id: clinic-id }
      (merge clinic {
        total-funding-received: (+ (get total-funding-received clinic) amount),
        active-proposals: new-proposals
      })
    )
    (ok true)
  )
)

;; Read-only functions

;; Get clinic details
(define-read-only (get-clinic (clinic-id uint))
  (map-get? clinics { clinic-id: clinic-id })
)

;; Get clinic by owner
(define-read-only (get-clinic-by-owner (owner principal))
  (match (map-get? clinic-owners { owner: owner })
    clinic-ref (map-get? clinics { clinic-id: (get clinic-id clinic-ref) })
    none
  )
)

;; Check if clinic is verified
(define-read-only (is-clinic-verified (clinic-id uint))
  (match (map-get? clinics { clinic-id: clinic-id })
    clinic (is-eq (get status clinic) STATUS_VERIFIED)
    false
  )
)

;; Get clinic status
(define-read-only (get-clinic-status (clinic-id uint))
  (match (map-get? clinics { clinic-id: clinic-id })
    clinic (ok {
      status: (get status clinic),
      is-active: (not (is-eq (get status clinic) STATUS_DEACTIVATED)),
      verification-block: (get verification-block clinic),
      verifier: (get verifier clinic)
    })
    (err ERR_CLINIC_NOT_FOUND)
  )
)

;; Get verification history
(define-read-only (get-verification-history (clinic-id uint) (block uint))
  (map-get? verification-history { clinic-id: clinic-id, block: block })
)

;; Get total clinics count
(define-read-only (get-total-clinics)
  (var-get total-clinics)
)

;; Get verified clinics count
(define-read-only (get-total-verified-clinics)
  (var-get total-verified-clinics)
)

;; Get active clinics count
(define-read-only (get-total-active-clinics)
  (var-get total-active-clinics)
)

;; Check if address is admin
(define-read-only (is-admin (address principal))
  (default-to false (get active (map-get? admins { admin: address })))
)

;; Get contract admin
(define-read-only (get-contract-admin)
  CONTRACT_ADMIN
)

;; Get clinic stats
(define-read-only (get-clinic-stats)
  {
    total-clinics: (var-get total-clinics),
    verified-clinics: (var-get total-verified-clinics),
    active-clinics: (var-get total-active-clinics),
    pending-clinics: (- (var-get total-active-clinics) (var-get total-verified-clinics))
  }
)

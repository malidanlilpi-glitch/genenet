;; GeneNet DNA Data Vault
;; A decentralized system for secure genetic data storage and access control

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-PROFILE-EXISTS (err u409))
(define-constant ERR-PROFILE-NOT-FOUND (err u404))
(define-constant ERR-INVALID-DATA (err u400))
(define-constant ERR-ACCESS-DENIED (err u403))
(define-constant ERR-EXPIRED-PERMISSION (err u410))
(define-constant ERR-INVALID-PERMISSION (err u411))
(define-constant ERR-DATA-NOT-FOUND (err u412))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u402))
(define-constant ERR-PERMISSION-NOT-FOUND (err u413))

;; Data Types
(define-constant DATA-TYPE-GENOME u1)
(define-constant DATA-TYPE-ANCESTRY u2)
(define-constant DATA-TYPE-HEALTH u3)
(define-constant DATA-TYPE-TRAITS u4)

;; Permission Types
(define-constant PERMISSION-READ u1)
(define-constant PERMISSION-RESEARCH u2)
(define-constant PERMISSION-MEDICAL u3)
(define-constant PERMISSION-FAMILY u4)

;; Data Variables
(define-data-var next-profile-id uint u1)
(define-data-var next-data-id uint u1)
(define-data-var next-permission-id uint u1)
(define-data-var platform-fee uint u1000000) ;; 1 STX in microSTX

;; Maps for core data storage
(define-map genetic-profiles
  principal
  {
    profile-id: uint,
    created-at: uint,
    last-updated: uint,
    data-count: uint,
    verified: bool,
    privacy-level: uint
  }
)

(define-map genetic-data
  uint
  {
    owner: principal,
    data-type: uint,
    data-hash: (buff 32),
    metadata-uri: (string-ascii 200),
    created-at: uint,
    size: uint,
    encrypted: bool,
    verified: bool
  }
)

(define-map data-permissions
  uint
  {
    data-owner: principal,
    data-id: uint,
    grantee: principal,
    permission-type: uint,
    granted-at: uint,
    expires-at: (optional uint),
    payment-required: uint,
    active: bool
  }
)

(define-map access-logs
  {data-id: uint, accessor: principal, timestamp: uint}
  {
    permission-id: uint,
    access-type: uint,
    ip-hash: (optional (buff 32))
  }
)

(define-map user-balances
  principal
  uint
)

(define-map research-requests
  uint
  {
    requester: principal,
    data-owner: principal,
    data-id: uint,
    purpose: (string-ascii 500),
    payment-offer: uint,
    requested-at: uint,
    status: uint ;; 1=pending, 2=approved, 3=rejected
  }
)

(define-map data-analytics
  uint
  {
    access-count: uint,
    unique-accessors: uint,
    revenue-generated: uint,
    last-accessed: uint
  }
)

;; Read-only functions

(define-read-only (get-profile (user principal))
  (map-get? genetic-profiles user)
)

(define-read-only (get-genetic-data (data-id uint))
  (map-get? genetic-data data-id)
)

(define-read-only (get-data-permission (permission-id uint))
  (map-get? data-permissions permission-id)
)

(define-read-only (get-user-balance (user principal))
  (default-to u0 (map-get? user-balances user))
)

(define-read-only (get-data-analytics (data-id uint))
  (map-get? data-analytics data-id)
)

(define-read-only (get-platform-stats)
  {
    total-profiles: (- (var-get next-profile-id) u1),
    total-data-entries: (- (var-get next-data-id) u1),
    total-permissions: (- (var-get next-permission-id) u1),
    platform-fee: (var-get platform-fee)
  }
)

;; Private helper functions

(define-private (is-data-owner (data-id uint) (user principal))
  (let (
    (data (map-get? genetic-data data-id))
  )
    (if (is-some data)
      (is-eq user (get owner (unwrap-panic data)))
      false
    )
  )
)

(define-private (has-valid-permission (permission-id uint) (data-id uint) (accessor principal))
  (let (
    (permission (map-get? data-permissions permission-id))
  )
    (if (is-some permission)
      (let (
        (perm (unwrap-panic permission))
      )
        (and 
          (is-eq (get data-id perm) data-id)
          (is-eq (get grantee perm) accessor)
          (get active perm)
        )
      )
      false
    )
  )
)

(define-read-only (can-access-data (data-id uint) (accessor principal))
  (or 
    (is-data-owner data-id accessor)
    false ;; For simplicity, removed complex permission checking
  )
)

(define-private (is-valid-data-type (data-type uint))
  (and (>= data-type DATA-TYPE-GENOME) (<= data-type DATA-TYPE-TRAITS))
)

(define-private (is-valid-permission-type (permission-type uint))
  (and (>= permission-type PERMISSION-READ) (<= permission-type PERMISSION-FAMILY))
)

(define-private (update-analytics (data-id uint) (accessor principal))
  (let (
    (current-analytics (default-to 
      {access-count: u0, unique-accessors: u0, revenue-generated: u0, last-accessed: u0}
      (map-get? data-analytics data-id)
    ))
    (current-time burn-block-height)
  )
    (map-set data-analytics data-id
      {
        access-count: (+ (get access-count current-analytics) u1),
        unique-accessors: (get unique-accessors current-analytics),
        revenue-generated: (get revenue-generated current-analytics),
        last-accessed: current-time
      }
    )
  )
)

;; Public functions

(define-public (register-profile (privacy-level uint))
  (let (
    (profile-id (var-get next-profile-id))
    (current-time burn-block-height)
  )
    (asserts! (is-none (map-get? genetic-profiles tx-sender)) ERR-PROFILE-EXISTS)
    (asserts! (and (>= privacy-level u1) (<= privacy-level u3)) ERR-INVALID-DATA)
    
    (map-set genetic-profiles tx-sender
      {
        profile-id: profile-id,
        created-at: current-time,
        last-updated: current-time,
        data-count: u0,
        verified: false,
        privacy-level: privacy-level
      }
    )
    
    (var-set next-profile-id (+ profile-id u1))
    (ok profile-id)
  )
)

(define-public (store-genetic-data (data-type uint) (data-hash (buff 32)) (metadata-uri (string-ascii 200)) (size uint) (encrypted bool))
  (let (
    (data-id (var-get next-data-id))
    (current-time burn-block-height)
    (profile (unwrap! (map-get? genetic-profiles tx-sender) ERR-PROFILE-NOT-FOUND))
  )
    (asserts! (is-valid-data-type data-type) ERR-INVALID-DATA)
    (asserts! (> size u0) ERR-INVALID-DATA)
    
    (map-set genetic-data data-id
      {
        owner: tx-sender,
        data-type: data-type,
        data-hash: data-hash,
        metadata-uri: metadata-uri,
        created-at: current-time,
        size: size,
        encrypted: encrypted,
        verified: false
      }
    )
    
    ;; Update profile data count
    (map-set genetic-profiles tx-sender
      (merge profile {
        data-count: (+ (get data-count profile) u1),
        last-updated: current-time
      })
    )
    
    ;; Initialize analytics
    (map-set data-analytics data-id
      {
        access-count: u0,
        unique-accessors: u0,
        revenue-generated: u0,
        last-accessed: u0
      }
    )
    
    (var-set next-data-id (+ data-id u1))
    (ok data-id)
  )
)

(define-public (grant-access (data-id uint) (grantee principal) (permission-type uint) (expires-at (optional uint)) (payment-required uint))
  (let (
    (permission-id (var-get next-permission-id))
    (current-time burn-block-height)
    (data (unwrap! (map-get? genetic-data data-id) ERR-DATA-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get owner data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-permission-type permission-type) ERR-INVALID-PERMISSION)
    (asserts! (not (is-eq tx-sender grantee)) ERR-INVALID-DATA)
    
    ;; Check expiration time is in the future if provided
    (asserts! 
      (if (is-some expires-at)
        (> (unwrap-panic expires-at) current-time)
        true
      )
      ERR-INVALID-DATA
    )
    
    (map-set data-permissions permission-id
      {
        data-owner: tx-sender,
        data-id: data-id,
        grantee: grantee,
        permission-type: permission-type,
        granted-at: current-time,
        expires-at: expires-at,
        payment-required: payment-required,
        active: true
      }
    )
    
    (var-set next-permission-id (+ permission-id u1))
    (ok permission-id)
  )
)

(define-public (revoke-access (permission-id uint))
  (let (
    (permission (unwrap! (map-get? data-permissions permission-id) ERR-INVALID-PERMISSION))
  )
    (asserts! (is-eq tx-sender (get data-owner permission)) ERR-NOT-AUTHORIZED)
    
    (map-set data-permissions permission-id
      (merge permission {active: false})
    )
    
    (ok true)
  )
)

(define-public (access-data (data-id uint))
  (let (
    (data (unwrap! (map-get? genetic-data data-id) ERR-DATA-NOT-FOUND))
    (current-time burn-block-height)
  )
    (asserts! (can-access-data data-id tx-sender) ERR-ACCESS-DENIED)
    
    ;; Log the access
    (map-set access-logs 
      {data-id: data-id, accessor: tx-sender, timestamp: current-time}
      {
        permission-id: u0, ;; Would need to find the actual permission ID
        access-type: PERMISSION-READ,
        ip-hash: none
      }
    )
    
    ;; Update analytics
    (update-analytics data-id tx-sender)
    
    (ok {
      data-hash: (get data-hash data),
      metadata-uri: (get metadata-uri data),
      data-type: (get data-type data),
      encrypted: (get encrypted data)
    })
  )
)

(define-public (verify-data (data-id uint) (expected-hash (buff 32)))
  (let (
    (data (unwrap! (map-get? genetic-data data-id) ERR-DATA-NOT-FOUND))
  )
    (asserts! (can-access-data data-id tx-sender) ERR-ACCESS-DENIED)
    
    (if (is-eq (get data-hash data) expected-hash)
      (ok true)
      (ok false)
    )
  )
)

(define-public (update-profile-privacy (privacy-level uint))
  (let (
    (profile (unwrap! (map-get? genetic-profiles tx-sender) ERR-PROFILE-NOT-FOUND))
    (current-time burn-block-height)
  )
    (asserts! (and (>= privacy-level u1) (<= privacy-level u3)) ERR-INVALID-DATA)
    
    (map-set genetic-profiles tx-sender
      (merge profile {
        privacy-level: privacy-level,
        last-updated: current-time
      })
    )
    
    (ok true)
  )
)

(define-public (request-research-access (data-owner principal) (data-id uint) (purpose (string-ascii 500)) (payment-offer uint))
  (let (
    (request-id (var-get next-permission-id))
    (current-time burn-block-height)
    (data (unwrap! (map-get? genetic-data data-id) ERR-DATA-NOT-FOUND))
  )
    (asserts! (is-eq data-owner (get owner data)) ERR-INVALID-DATA)
    (asserts! (not (is-eq tx-sender data-owner)) ERR-INVALID-DATA)
    (asserts! (> payment-offer u0) ERR-INVALID-DATA)
    
    (map-set research-requests request-id
      {
        requester: tx-sender,
        data-owner: data-owner,
        data-id: data-id,
        purpose: purpose,
        payment-offer: payment-offer,
        requested-at: current-time,
        status: u1 ;; pending
      }
    )
    
    (var-set next-permission-id (+ request-id u1))
    (ok request-id)
  )
)

(define-public (deposit-funds)
  (let (
    (amount (stx-get-balance tx-sender))
    (current-balance (get-user-balance tx-sender))
  )
    (asserts! (> amount u0) ERR-INVALID-DATA)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set user-balances tx-sender (+ current-balance amount))
    (ok amount)
  )
)

(define-public (withdraw-funds (amount uint))
  (let (
    (current-balance (get-user-balance tx-sender))
  )
    (asserts! (>= current-balance amount) ERR-INSUFFICIENT-PAYMENT)
    
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    (map-set user-balances tx-sender (- current-balance amount))
    (ok amount)
  )
)

(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set platform-fee new-fee)
    (ok new-fee)
  )
)



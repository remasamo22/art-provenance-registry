;; Art Provenance Registry - Blockchain-Powered Authentication System
;; Authenticate artworks and prevent forgery through immutable provenance tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-data (err u104))
(define-constant err-not-owner (err u105))
(define-constant err-not-expert (err u106))
(define-constant err-disputed (err u107))

;; Data Variables
(define-data-var artwork-counter uint u0)
(define-data-var gallery-counter uint u0)
(define-data-var transfer-counter uint u0)
(define-data-var exhibition-counter uint u0)

;; Data Maps

;; Artwork registry with complete metadata
(define-map artworks
  { artwork-id: uint }
  {
    title: (string-ascii 100),
    artist: (string-ascii 100),
    year-created: uint,
    medium: (string-ascii 100),
    dimensions: (string-ascii 50),
    current-owner: principal,
    original-owner: principal,
    registration-date: uint,
    certificate-number: (string-ascii 50),
    verified: bool,
    disputed: bool,
    current-location: (string-ascii 200)
  }
)

;; Ownership transfer history
(define-map ownership-history
  { transfer-id: uint }
  {
    artwork-id: uint,
    from-owner: principal,
    to-owner: principal,
    transfer-date: uint,
    transfer-price: uint,
    notes: (string-ascii 200)
  }
)

;; Artwork transfer tracking by artwork ID
(define-map artwork-transfers
  { artwork-id: uint, transfer-index: uint }
  { transfer-id: uint }
)

;; Counter for transfers per artwork
(define-map artwork-transfer-count
  { artwork-id: uint }
  { count: uint }
)

;; Gallery and institution registry
(define-map galleries
  { gallery-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 200),
    registration-date: uint,
    verified: bool,
    registered-by: principal
  }
)

;; Exhibition history tracking
(define-map exhibitions
  { exhibition-id: uint }
  {
    artwork-id: uint,
    gallery-id: uint,
    exhibition-name: (string-ascii 100),
    start-date: uint,
    end-date: uint,
    notes: (string-ascii 200)
  }
)

;; Expert verifier authorization
(define-map expert-verifiers
  { expert: principal }
  {
    authorized: bool,
    specialization: (string-ascii 100),
    authorization-date: uint,
    verifications-count: uint
  }
)

;; Verification records
(define-map verifications
  { artwork-id: uint, verifier: principal }
  {
    verification-date: uint,
    verified: bool,
    notes: (string-ascii 300)
  }
)

;; Dispute records
(define-map disputes
  { artwork-id: uint }
  {
    reporter: principal,
    report-date: uint,
    reason: (string-ascii 300),
    resolved: bool,
    resolution-date: uint,
    resolution-notes: (string-ascii 300)
  }
)

;; Private Functions

(define-private (increment-artwork-counter)
  (let ((current (var-get artwork-counter)))
    (var-set artwork-counter (+ current u1))
    current
  )
)

(define-private (increment-gallery-counter)
  (let ((current (var-get gallery-counter)))
    (var-set gallery-counter (+ current u1))
    current
  )
)

(define-private (increment-transfer-counter)
  (let ((current (var-get transfer-counter)))
    (var-set transfer-counter (+ current u1))
    current
  )
)

(define-private (increment-exhibition-counter)
  (let ((current (var-get exhibition-counter)))
    (var-set exhibition-counter (+ current u1))
    current
  )
)

(define-private (get-artwork-transfer-count (artwork-id uint))
  (default-to u0
    (get count (map-get? artwork-transfer-count { artwork-id: artwork-id }))
  )
)

(define-private (increment-artwork-transfers (artwork-id uint))
  (let ((current-count (get-artwork-transfer-count artwork-id)))
    (map-set artwork-transfer-count
      { artwork-id: artwork-id }
      { count: (+ current-count u1) }
    )
    current-count
  )
)

;; Public Functions

;; Register a new artwork with complete provenance details
(define-public (register-artwork
    (title (string-ascii 100))
    (artist (string-ascii 100))
    (year-created uint)
    (medium (string-ascii 100))
    (dimensions (string-ascii 50))
    (certificate-number (string-ascii 50))
  )
  (let
    (
      (artwork-id (+ (var-get artwork-counter) u1))
    )
    (asserts! (> (len title) u0) err-invalid-data)
    (asserts! (> (len artist) u0) err-invalid-data)
    (asserts! (> year-created u0) err-invalid-data)
    
    (map-set artworks
      { artwork-id: artwork-id }
      {
        title: title,
        artist: artist,
        year-created: year-created,
        medium: medium,
        dimensions: dimensions,
        current-owner: tx-sender,
        original-owner: tx-sender,
        registration-date: stacks-block-height,
        certificate-number: certificate-number,
        verified: false,
        disputed: false,
        current-location: ""
      }
    )
    (increment-artwork-counter)
    (ok artwork-id)
  )
)

;; Transfer artwork ownership to a new owner
(define-public (transfer-ownership
    (artwork-id uint)
    (new-owner principal)
    (transfer-price uint)
    (notes (string-ascii 200))
  )
  (let
    (
      (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
      (transfer-id (+ (var-get transfer-counter) u1))
      (transfer-index (increment-artwork-transfers artwork-id))
    )
    (asserts! (is-eq tx-sender (get current-owner artwork)) err-not-owner)
    (asserts! (not (get disputed artwork)) err-disputed)
    
    ;; Record the transfer
    (map-set ownership-history
      { transfer-id: transfer-id }
      {
        artwork-id: artwork-id,
        from-owner: tx-sender,
        to-owner: new-owner,
        transfer-date: stacks-block-height,
        transfer-price: transfer-price,
        notes: notes
      }
    )
    
    ;; Link transfer to artwork
    (map-set artwork-transfers
      { artwork-id: artwork-id, transfer-index: transfer-index }
      { transfer-id: transfer-id }
    )
    
    ;; Update artwork owner
    (map-set artworks
      { artwork-id: artwork-id }
      (merge artwork { current-owner: new-owner })
    )
    
    (increment-transfer-counter)
    (ok transfer-id)
  )
)

;; Verify artwork authenticity by authorized expert
(define-public (verify-artwork
    (artwork-id uint)
    (notes (string-ascii 300))
  )
  (let
    (
      (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
      (expert-info (unwrap! (map-get? expert-verifiers { expert: tx-sender }) err-not-expert))
    )
    (asserts! (get authorized expert-info) err-unauthorized)
    
    ;; Record verification
    (map-set verifications
      { artwork-id: artwork-id, verifier: tx-sender }
      {
        verification-date: stacks-block-height,
        verified: true,
        notes: notes
      }
    )
    
    ;; Update artwork verification status
    (map-set artworks
      { artwork-id: artwork-id }
      (merge artwork { verified: true })
    )
    
    ;; Increment verifier's count
    (map-set expert-verifiers
      { expert: tx-sender }
      (merge expert-info { verifications-count: (+ (get verifications-count expert-info) u1) })
    )
    
    (ok true)
  )
)

;; Register a gallery or institution
(define-public (register-gallery
    (name (string-ascii 100))
    (location (string-ascii 200))
  )
  (let
    (
      (gallery-id (+ (var-get gallery-counter) u1))
    )
    (asserts! (> (len name) u0) err-invalid-data)
    
    (map-set galleries
      { gallery-id: gallery-id }
      {
        name: name,
        location: location,
        registration-date: stacks-block-height,
        verified: false,
        registered-by: tx-sender
      }
    )
    (increment-gallery-counter)
    (ok gallery-id)
  )
)

;; Add exhibition record for artwork
(define-public (add-exhibition-record
    (artwork-id uint)
    (gallery-id uint)
    (exhibition-name (string-ascii 100))
    (start-date uint)
    (end-date uint)
    (notes (string-ascii 200))
  )
  (let
    (
      (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
      (gallery (unwrap! (map-get? galleries { gallery-id: gallery-id }) err-not-found))
      (exhibition-id (+ (var-get exhibition-counter) u1))
    )
    (asserts! (is-eq tx-sender (get current-owner artwork)) err-not-owner)
    (asserts! (< start-date end-date) err-invalid-data)
    
    (map-set exhibitions
      { exhibition-id: exhibition-id }
      {
        artwork-id: artwork-id,
        gallery-id: gallery-id,
        exhibition-name: exhibition-name,
        start-date: start-date,
        end-date: end-date,
        notes: notes
      }
    )
    (increment-exhibition-counter)
    (ok exhibition-id)
  )
)

;; Flag artwork as disputed
(define-public (flag-dispute
    (artwork-id uint)
    (reason (string-ascii 300))
  )
  (let
    (
      (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
    )
    (asserts! (> (len reason) u0) err-invalid-data)
    
    (map-set disputes
      { artwork-id: artwork-id }
      {
        reporter: tx-sender,
        report-date: stacks-block-height,
        reason: reason,
        resolved: false,
        resolution-date: u0,
        resolution-notes: ""
      }
    )
    
    (map-set artworks
      { artwork-id: artwork-id }
      (merge artwork { disputed: true })
    )
    
    (ok true)
  )
)

;; Resolve dispute (contract owner only)
(define-public (resolve-dispute
    (artwork-id uint)
    (resolution-notes (string-ascii 300))
  )
  (let
    (
      (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
      (dispute (unwrap! (map-get? disputes { artwork-id: artwork-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get disputed artwork) err-not-found)
    
    (map-set disputes
      { artwork-id: artwork-id }
      (merge dispute {
        resolved: true,
        resolution-date: stacks-block-height,
        resolution-notes: resolution-notes
      })
    )
    
    (map-set artworks
      { artwork-id: artwork-id }
      (merge artwork { disputed: false })
    )
    
    (ok true)
  )
)

;; Update artwork location
(define-public (update-artwork-location
    (artwork-id uint)
    (new-location (string-ascii 200))
  )
  (let
    (
      (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get current-owner artwork)) err-not-owner)
    
    (map-set artworks
      { artwork-id: artwork-id }
      (merge artwork { current-location: new-location })
    )
    (ok true)
  )
)

;; Add expert verifier (contract owner only)
(define-public (add-expert-verifier
    (expert principal)
    (specialization (string-ascii 100))
  )
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> (len specialization) u0) err-invalid-data)
    
    (map-set expert-verifiers
      { expert: expert }
      {
        authorized: true,
        specialization: specialization,
        authorization-date: stacks-block-height,
        verifications-count: u0
      }
    )
    (ok true)
  )
)

;; Remove expert verifier authorization (contract owner only)
(define-public (remove-expert-verifier (expert principal))
  (let
    (
      (expert-info (unwrap! (map-get? expert-verifiers { expert: expert }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set expert-verifiers
      { expert: expert }
      (merge expert-info { authorized: false })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get complete artwork details
(define-read-only (get-artwork-details (artwork-id uint))
  (map-get? artworks { artwork-id: artwork-id })
)

;; Get ownership transfer record
(define-read-only (get-transfer-details (transfer-id uint))
  (map-get? ownership-history { transfer-id: transfer-id })
)

;; Get specific transfer for an artwork
(define-read-only (get-artwork-transfer (artwork-id uint) (transfer-index uint))
  (let
    (
      (transfer-link (map-get? artwork-transfers { artwork-id: artwork-id, transfer-index: transfer-index }))
    )
    (match transfer-link
      link (map-get? ownership-history { transfer-id: (get transfer-id link) })
      none
    )
  )
)

;; Get total number of transfers for an artwork
(define-read-only (get-artwork-transfer-total (artwork-id uint))
  (ok (get-artwork-transfer-count artwork-id))
)

;; Get verification record
(define-read-only (get-verification-status (artwork-id uint) (verifier principal))
  (map-get? verifications { artwork-id: artwork-id, verifier: verifier })
)

;; Check if address is authorized expert
(define-read-only (is-expert-verifier (expert principal))
  (match (map-get? expert-verifiers { expert: expert })
    expert-info (ok (get authorized expert-info))
    (ok false)
  )
)

;; Get gallery information
(define-read-only (get-gallery-info (gallery-id uint))
  (map-get? galleries { gallery-id: gallery-id })
)

;; Get exhibition details
(define-read-only (get-exhibition-details (exhibition-id uint))
  (map-get? exhibitions { exhibition-id: exhibition-id })
)

;; Get dispute information
(define-read-only (get-dispute-info (artwork-id uint))
  (map-get? disputes { artwork-id: artwork-id })
)

;; Check if artwork exists
(define-read-only (check-artwork-exists (artwork-id uint))
  (ok (is-some (map-get? artworks { artwork-id: artwork-id })))
)

;; Get expert verifier information
(define-read-only (get-expert-info (expert principal))
  (map-get? expert-verifiers { expert: expert })
)

;; Get current artwork counter
(define-read-only (get-total-artworks)
  (ok (var-get artwork-counter))
)

;; Get current gallery counter
(define-read-only (get-total-galleries)
  (ok (var-get gallery-counter))
)

;; Get current transfer counter
(define-read-only (get-total-transfers)
  (ok (var-get transfer-counter))
)

;; Get current exhibition counter
(define-read-only (get-total-exhibitions)
  (ok (var-get exhibition-counter))
)

;; title: art-provenance-registry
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

